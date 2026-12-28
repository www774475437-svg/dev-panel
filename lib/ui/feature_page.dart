import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/apps.dart';
import '../data/hub.dart';
import '../data/models.dart';
import '../services/fire.dart';
import 'kit.dart';

/// The mark of each feature. None of them pictures a living being.
IconData featureIcon(String k) => switch (k) {
      'people' => CupertinoIcons.rectangle_stack_fill,
      'link' => CupertinoIcons.link,
      'gift' => CupertinoIcons.gift_fill,
      'megaphone' => CupertinoIcons.chart_bar_square_fill,
      'bug' => CupertinoIcons.exclamationmark_triangle_fill,
      'play' => CupertinoIcons.play_rectangle_fill,
      'hand' => CupertinoIcons.tray_arrow_down_fill,
      'bag' => CupertinoIcons.bag_fill,
      'list' => CupertinoIcons.list_bullet,
      'clock' => CupertinoIcons.clock_fill,
      'flame' => CupertinoIcons.flame_fill,
      'search' => CupertinoIcons.search,
      'server' => CupertinoIcons.cloud_fill,
      'quote' => CupertinoIcons.text_quote,
      'shield' => CupertinoIcons.shield_fill,
      'question' => CupertinoIcons.question_circle_fill,
      'calendar' => CupertinoIcons.calendar,
      _ => CupertinoIcons.square_grid_2x2_fill,
    };

/// One feature of one app, opened: its numbers, its chart and its lists.
class FeaturePage extends StatefulWidget {
  final AppDef app;
  final Feature f;
  const FeaturePage(this.app, this.f, {super.key});
  @override
  State<FeaturePage> createState() => _FeaturePageState();
}

class _FeaturePageState extends State<FeaturePage> {
  FData? _d;
  String _err = '';
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _busy = true);
    FData? d;
    var err = '';
    try {
      d = await widget.f.load();
    } on FireError catch (e) {
      err = e.message.isNotEmpty && !e.message.contains(' ') ? e.ar : (e.message.isNotEmpty && RegExp('[\u0600-\u06FF]').hasMatch(e.message) ? e.message : e.ar);
    } catch (_) {
      err = 'وصلت البيانات بصيغة لم أفهمها.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (d != null) _d = d;
      _err = err;
    });
  }

  Future<void> _tap(BuildContext c, FRow r) async {
    final b = c.findRenderObject() as RenderBox;
    final a = await showGlassMenu<Act>(context, b.localToGlobal(b.size.center(Offset.zero)), [for (final x in r.acts) MenuItem(x, x.label, null, x.danger ? kRed : null)]);
    if (a == null || !mounted) return;
    if (a.ask.isNotEmpty && !await sure(context, a.label, a.ask, yes: a.label, danger: a.danger)) return;
    final e = await Hub.I.run(a);
    if (!mounted) return;
    toast(context, e ?? 'تمّ', bad: e != null);
    if (e == null) _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return Page1(title: widget.f.title, onRefresh: _load, actions: [RoundButton(CupertinoIcons.arrow_clockwise, 'حدّث', busy: _busy, onTap: _load)], children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
        child: Row(children: [
          AppIcon(widget.app, size: 26),
          const SizedBox(width: 9),
          Expanded(child: Text(widget.app.name, style: TextStyle(fontSize: 14.5, color: mutedOf(context), fontWeight: FontWeight.w600))),
        ]),
      ),
      if (_err.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 12), child: Text(_err, style: const TextStyle(color: kAmber, fontSize: 14, height: 1.6, fontWeight: FontWeight.w600))),
      if (d == null && _busy) const Ghosts(n: 6),
      if (d == null && !_busy && _err.isNotEmpty) Center(child: Padding(padding: const EdgeInsets.only(top: 20), child: SizedBox(width: 180, child: Pill('أعد المحاولة', onTap: _load)))),
      if (d != null) ...[
        if (d.days.any((x) => x.v > 0))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(d.daysTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4)), const SizedBox(height: 4), Bars(d.days)])),
          ),
        for (final g in d.groups) StatBox(g),
        if (d.note.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 6), child: Text(d.note, style: TextStyle(fontSize: 13, height: 1.7, color: mutedOf(context)))),
        for (final s in d.sections) ...[
          Head(s.title),
          if (s.rows.isEmpty)
            const Rows([RowTile(title: 'لا شيء')])
          else
            Rows([
              for (final r in s.rows)
                Builder(
                  builder: (c) => Tap(
                    onTap: r.acts.isEmpty ? null : () => _tap(c, r),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (r.hot) Padding(padding: const EdgeInsetsDirectional.only(end: 9, top: 8), child: Container(width: 7, height: 7, decoration: BoxDecoration(color: toneOf(context), shape: BoxShape.circle))),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.55)),
                            if (r.sub.isNotEmpty) Text(r.sub, style: TextStyle(fontSize: 12.8, height: 1.65, color: mutedOf(context))),
                          ]),
                        ),
                        if (r.trail.isNotEmpty) Padding(padding: const EdgeInsetsDirectional.only(start: 10, top: 2), child: Text(r.trail, style: TextStyle(fontSize: 13, color: mutedOf(context), fontWeight: FontWeight.w600))),
                        if (r.acts.isNotEmpty) Padding(padding: const EdgeInsetsDirectional.only(start: 6, top: 3), child: Icon(CupertinoIcons.ellipsis, size: 16, color: mutedOf(context))),
                      ]),
                    ),
                  ),
                )
            ]),
          if (s.note.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(24, 10, 24, 0), child: Text(s.note, style: TextStyle(fontSize: 12.8, height: 1.7, color: mutedOf(context)))),
        ],
      ],
    ]);
  }
}
