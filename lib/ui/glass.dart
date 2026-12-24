import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'kit.dart';

/// The crystal pieces of «صدى السلفية», the same shapes and the same movement.

class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double tint;
  final bool lifted;
  const Glass({super.key, required this.child, this.radius = 28, this.tint = 1, this.lifted = true});
  @override
  Widget build(BuildContext context) {
    final night = dark(context);
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: lifted
            ? [
                BoxShadow(color: Colors.black.withValues(alpha: night ? 0.35 : 0.10), blurRadius: 22, offset: const Offset(0, 8)),
                BoxShadow(color: Colors.black.withValues(alpha: night ? 0.2 : 0.04), blurRadius: 3, offset: const Offset(0, 1)),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: night
                    ? [Colors.white.withValues(alpha: 0.16 * tint), Colors.white.withValues(alpha: 0.07 * tint)]
                    : [Colors.white.withValues(alpha: (0.82 * tint).clamp(0.0, 1.0)), Colors.white.withValues(alpha: (0.62 * tint).clamp(0.0, 1.0))],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: night ? 0.18 : 0.9), width: 1.2),
            ),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    );
  }
}

/// The beat of a button under the finger: it sinks a little, then springs back.
class Pulse extends StatefulWidget {
  final Widget child;
  final double low;
  const Pulse({super.key, required this.child, this.low = 0.95});
  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> {
  bool _down = false;
  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _down ? widget.low : 1,
          duration: Duration(milliseconds: _down ? 90 : 460),
          curve: _down ? Curves.easeOut : Curves.elasticOut,
          child: widget.child,
        ),
      );
}

/// A round crystal button, one size everywhere.
class GlassCircle extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color? color;
  final String? tip;
  const GlassCircle(this.icon, {super.key, this.onTap, this.size = 46, this.color, this.tip});
  @override
  Widget build(BuildContext context) {
    final w = Pulse(
      low: 0.9,
      child: Glass(
        radius: size / 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: SizedBox(width: size, height: size, child: Icon(icon, size: size * 0.48, color: color ?? inkOf(context))),
        ),
      ),
    );
    return tip == null ? w : Tooltip(message: tip!, child: w);
  }
}

/// The round way-back button: white and a little see-through, like the phone's.
class CrystalBack extends StatelessWidget {
  const CrystalBack({super.key});
  @override
  Widget build(BuildContext context) {
    final night = dark(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: night ? 0.3 : 0.10), blurRadius: 12, offset: const Offset(0, 3))],
      ),
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: night
                    ? [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0.09)]
                    : [Colors.white.withValues(alpha: 0.86), Colors.white.withValues(alpha: 0.64)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: night ? 0.18 : 0.95), width: 1),
            ),
            child: Icon(CupertinoIcons.chevron_right, size: 21, color: inkOf(context)),
          ),
        ),
      ),
    );
  }
}

/// A strip of places with one lens that slides to the chosen one and follows the finger.
class LensTabs extends StatefulWidget {
  final List<String> items;
  final int selected;
  final ValueChanged<int> onChanged;
  final List<Color?>? tones;
  final double height;
  const LensTabs({super.key, required this.items, required this.selected, required this.onChanged, this.tones, this.height = 44});
  @override
  State<LensTabs> createState() => _LensTabsState();
}

class _LensTabsState extends State<LensTabs> {
  int? _drag;
  @override
  Widget build(BuildContext context) {
    final night = dark(context);
    final idle = night ? const Color(0xFF96A19C) : const Color(0xFF5F6B66);
    final n = widget.items.length;
    final at = _drag ?? widget.selected;
    Color toneAt(int i) => widget.tones?[i] ?? toneOf(context);
    return Container(
      height: widget.height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: night ? Colors.white.withValues(alpha: 0.08) : const Color(0x12000000),
        borderRadius: BorderRadius.circular(widget.height / 2),
      ),
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth / n;
        // right to left: the first place is at the right
        int idx(double dx) => ((c.maxWidth - dx) / w).floor().clamp(0, n - 1);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final i = idx(d.localPosition.dx);
            if (i != widget.selected) {
              HapticFeedback.selectionClick();
              widget.onChanged(i);
            }
          },
          onHorizontalDragStart: (d) => setState(() => _drag = idx(d.localPosition.dx)),
          onHorizontalDragUpdate: (d) {
            final i = idx(d.localPosition.dx);
            if (i != _drag) {
              HapticFeedback.selectionClick();
              setState(() => _drag = i);
            }
          },
          onHorizontalDragCancel: () => setState(() => _drag = null),
          onHorizontalDragEnd: (_) {
            final i = _drag;
            setState(() => _drag = null);
            if (i != null && i != widget.selected) widget.onChanged(i);
          },
          child: Stack(clipBehavior: Clip.none, children: [
            AnimatedPositionedDirectional(
              duration: Duration(milliseconds: _drag == null ? 340 : 150),
              curve: _drag == null ? Curves.easeOutBack : Curves.easeOut,
              start: at * w - (_drag == null ? 0 : 3),
              top: _drag == null ? 0 : -3,
              bottom: _drag == null ? 0 : -3,
              width: w + (_drag == null ? 0 : 6),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: night ? Colors.white.withValues(alpha: _drag == null ? 0.16 : 0.24) : Colors.white,
                  borderRadius: BorderRadius.circular(widget.height / 2 - 3),
                  border: Border.all(color: Colors.white.withValues(alpha: night ? 0.14 : 1)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: _drag == null ? 0.08 : 0.18), blurRadius: _drag == null ? 8 : 16, offset: const Offset(0, 3))
                  ],
                ),
              ),
            ),
            Row(children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(widget.items[i],
                            maxLines: 1,
                            style: TextStyle(
                                fontSize: 14, fontWeight: i == at ? FontWeight.w700 : FontWeight.w500, color: i == at ? toneAt(i) : idle)),
                      ),
                    ),
                  ),
                ),
            ]),
          ]),
        );
      }),
    );
  }
}

// ───────────────────────── crystal menus ─────────────────────────

class MenuItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Color? color;
  const MenuItem(this.value, this.label, [this.icon, this.color]);
}

/// A crystal menu that opens out of its button; a finger held down slides over the rows and the
/// row under it lights, and lifting the finger chooses it.
Future<T?> showGlassMenu<T>(BuildContext context, Offset at, List<MenuItem<T>> items) {
  HapticFeedback.selectionClick();
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '',
    barrierColor: Colors.black.withValues(alpha: 0.08),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, a, _) => _GlassMenu<T>(at: at, items: items, anim: a),
  );
}

/// Opens the crystal menu out of the widget [c] belongs to.
Future<T?> showGlassMenuFrom<T>(BuildContext c, List<MenuItem<T>> items) {
  final box = c.findRenderObject() as RenderBox;
  final at = box.localToGlobal(box.size.center(Offset.zero));
  return showGlassMenu<T>(c, at, items);
}

class _GlassMenu<T> extends StatefulWidget {
  final Offset at;
  final List<MenuItem<T>> items;
  final Animation<double> anim;
  const _GlassMenu({required this.at, required this.items, required this.anim});
  @override
  State<_GlassMenu<T>> createState() => _GlassMenuState<T>();
}

class _GlassMenuState<T> extends State<_GlassMenu<T>> {
  static const _rowH = 50.0;
  int? _hot;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final night = dark(context);
    const w = 260.0;
    final maxH = mq.size.height - mq.padding.top - mq.padding.bottom - 40;
    final h = math.min(widget.items.length * _rowH + 12, maxH);
    final left = (widget.at.dx - w / 2).clamp(12.0, mq.size.width - w - 12);
    final roomBelow = mq.size.height - mq.padding.bottom - 12 - (widget.at.dy + 18);
    final down = roomBelow >= h || widget.at.dy < mq.size.height / 2;
    var top = down ? widget.at.dy + 18 : widget.at.dy - 18 - h;
    top = top.clamp(mq.padding.top + 8, mq.size.height - mq.padding.bottom - h - 8);
    final ax = ((widget.at.dx - left) / w) * 2 - 1;
    final scroll = widget.items.length * _rowH + 12 > maxH;
    int? rowAt(Offset p) {
      final i = ((p.dy - 6) / _rowH).floor();
      return (i < 0 || i >= widget.items.length || p.dx < 0 || p.dx > w) ? null : i;
    }

    void pick(int? i) {
      if (i == null) return;
      HapticFeedback.selectionClick();
      Navigator.of(context).pop(widget.items[i].value);
    }

    Widget row(int i) {
      final it = widget.items[i];
      final c = it.color ?? inkOf(context);
      return AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        height: _rowH,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _hot == i ? (night ? Colors.white.withValues(alpha: 0.14) : Colors.black.withValues(alpha: 0.07)) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(children: [
          if (it.icon != null) ...[Icon(it.icon, size: 21, color: c), const SizedBox(width: 12)],
          Expanded(
            child: Text(it.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: 'Plex', fontSize: 15.5, fontWeight: FontWeight.w500, decoration: TextDecoration.none, color: c)),
          ),
        ]),
      );
    }

    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < widget.items.length; i++) row(i)]),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(children: [
        Positioned(
          left: left,
          top: top,
          width: w,
          height: h,
          child: AnimatedBuilder(
            animation: widget.anim,
            builder: (_, child) {
              final v = Curves.easeOutBack.transform(widget.anim.value.clamp(0.0, 1.0));
              return Opacity(
                opacity: widget.anim.value.clamp(0.0, 1.0),
                child: Transform.scale(scale: 0.3 + 0.7 * v, alignment: Alignment(ax.clamp(-1.0, 1.0), down ? -1 : 1), child: child),
              );
            },
            child: Glass(
              radius: 26,
              tint: 1.1,
              child: scroll
                  ? ListView(padding: EdgeInsets.zero, children: [
                      for (var i = 0; i < widget.items.length; i++) InkWell(onTap: () => pick(i), child: row(i)),
                    ])
                  : GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanDown: (d) {
                        final i = rowAt(d.localPosition);
                        setState(() => _hot = i);
                      },
                      onPanUpdate: (d) {
                        final i = rowAt(d.localPosition);
                        if (i != _hot) {
                          if (i != null) HapticFeedback.selectionClick();
                          setState(() => _hot = i);
                        }
                      },
                      onPanCancel: () => setState(() => _hot = null),
                      onPanEnd: (_) => pick(_hot),
                      onTapUp: (d) => pick(rowAt(d.localPosition)),
                      child: body,
                    ),
            ),
          ),
        ),
      ]),
    );
  }
}

