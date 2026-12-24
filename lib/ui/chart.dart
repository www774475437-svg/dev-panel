import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import 'kit.dart';

/// Days as rounded bars that rise one after the other; a finger sliding over them reads each day.
class Bars extends StatefulWidget {
  final List<DayPoint> days;
  final double height;
  final Color? tone, idle, words;

  /// Says a day's number only once he touches it.
  final bool quiet;
  const Bars(this.days, {super.key, this.quiet = false, this.height = 130, this.tone, this.idle, this.words});
  @override
  State<Bars> createState() => _BarsState();
}

class _BarsState extends State<Bars> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
  int? _at;

  @override
  void didUpdateWidget(Bars o) {
    super.didUpdateWidget(o);
    if (o.days.length != widget.days.length) {
      _at = null;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.days;
    if (d.isEmpty) return const SizedBox();
    final at = (_at ?? d.length - 1).clamp(0, d.length - 1);
    final tone = widget.tone ?? toneOf(context), idle = widget.idle ?? tone.withValues(alpha: .26), words = widget.words ?? mutedOf(context);
    void pick(double x, double w) {
      final i = (d.length - 1 - (x / w * d.length).floor()).clamp(0, d.length - 1);
      if (i != _at) {
        HapticFeedback.selectionClick();
        setState(() => _at = i);
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!widget.quiet || _at != null)
        Text('${num1(d[at].v)}  ·  ${at == d.length - 1 ? 'اليوم حتى الآن' : fullDay(d[at].day)}', style: TextStyle(fontSize: 13.5, height: 1.4, color: words, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, c) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (e) => pick(e.localPosition.dx, c.maxWidth),
          onHorizontalDragUpdate: (e) => pick(e.localPosition.dx, c.maxWidth),
          child: RepaintBoundary(child: AnimatedBuilder(animation: _c, builder: (_, __) => CustomPaint(size: Size(c.maxWidth, widget.height), painter: _BarsPaint(d, at, _c.value, tone, idle)))),
        ),
      ),
      const SizedBox(height: 7),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(dayAr(d.first.day), style: TextStyle(fontSize: 11.5, color: words)),
        Text('اليوم', style: TextStyle(fontSize: 11.5, color: words)),
      ]),
    ]);
  }
}

class _BarsPaint extends CustomPainter {
  final List<DayPoint> d;
  final int at;
  final double t;
  final Color tone, idle;
  const _BarsPaint(this.d, this.at, this.t, this.tone, this.idle);
  @override
  void paint(Canvas canvas, Size s) {
    final n = d.length, top = d.fold<num>(1, (a, b) => b.v > a ? b.v : a), w = s.width / n;
    final gap = (w * .22).clamp(1.2, 6.0);
    for (var i = 0; i < n; i++) {
      // each day starts a little after the one before it
      final k = Curves.easeOutCubic.transform(((t * 1.5) - .5 * i / n).clamp(0.0, 1.0));
      final h = d[i].v == 0 ? 3.0 : 4 + (s.height - 4) * (d[i].v / top) * k;
      // the first day stands at the right
      final x = s.width - (i + 1) * w;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + gap / 2, s.height - h, w - gap, h), Radius.circular((w - gap) / 2 > 6 ? 6 : (w - gap) / 2)), Paint()..color = i == at ? tone : idle);
    }
  }

  @override
  bool shouldRepaint(_BarsPaint o) => o.at != at || o.t != t || o.d != d || o.tone != tone;
}
