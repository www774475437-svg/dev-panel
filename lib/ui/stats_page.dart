import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/apps.dart';
import '../data/hub.dart';
import 'app_page.dart';
import 'kit.dart';

class StatsPage extends StatefulWidget {
  final ScrollController? controller;
  const StatsPage({super.key, this.controller});
  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  int _tab = 0, _span = 0;
  static const _spans = [7, 14, 30];
  static const _by = ['فتحوا اليوم', 'المسجّلون', 'جدد الأسبوع', 'التحميلات'];

  int? _v(AppDef a) {
    final s = Hub.I.stats[a.id];
    return switch (_tab) { 0 => s?.activeDay, 1 => s?.users, 2 => s?.newWeek, _ => Hub.I.outside[a.id]?.downloads };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, all30 = h.opens(30), d = all30.sublist(30 - _spans[_span]);
          final ch = Hub.change(all30, _span == 0 ? 7 : 14), sum = d.fold<num>(0, (a, b) => a + b.v), top0 = d.reduce((a, b) => b.v > a.v ? b : a);
          final list = [for (final a in h.shown) if (_v(a) != null) a]..sort((a, b) => _v(b)!.compareTo(_v(a)!));
          final none = [for (final a in h.shown) if (_v(a) == null) a];
          final top = list.isEmpty || _v(list.first) == 0 ? 1 : _v(list.first)!;
          final all = list.fold<int>(0, (n, a) => n + _v(a)!);
          return Page1(
            title: 'الإحصائيات',
            root: true,
            controller: widget.controller,
            onRefresh: () => h.refreshStats(force: true),
            actions: [RoundButton(CupertinoIcons.arrow_clockwise, 'حدّث', busy: h.statsBusy, onTap: () => h.refreshStats(force: true))],
            children: [
              if (d.any((x) => x.v > 0))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        const Expanded(child: Text('زيارات تطبيقاتك', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, height: 1.4))),
                        if (ch != null)
                          Row(children: [
                            Icon(ch >= 0 ? CupertinoIcons.arrow_up_right : CupertinoIcons.arrow_down_right, size: 15, color: ch >= 0 ? toneOf(context) : kRed),
                            const SizedBox(width: 3),
                            Text('${ch.abs()}%', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ch >= 0 ? toneOf(context) : kRed)),
                          ]),
                      ]),
                      const SizedBox(height: 12),
                      Tabs1(const ['7 أيام', '14 يومًا', '30 يومًا'], _span, (i) => setState(() => _span = i)),
                      const SizedBox(height: 14),
                      Bars(d, height: 140),
                      Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 14), color: lineOf(context)),
                      Row(children: [
                        for (final x in [('المجموع', num1(sum)), ('معدل اليوم', num1((sum / d.length).round())), ('أعلى يوم', '${num1(top0.v)}، ${dayAr(top0.day)}')])
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              FittedBox(fit: BoxFit.scaleDown, child: Text(x.$2, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.4))),
                              Text(x.$1, style: TextStyle(fontSize: 12.5, height: 1.5, color: mutedOf(context))),
                            ]),
                          )
                      ]),
                      const SizedBox(height: 10),
                      Text('مجموع ${[for (final a in h.shown) if (Hub.opensChart.contains(a.id) && (h.stats[a.id]?.days.isNotEmpty ?? false)) a.name].join('، ')}. كل جهاز يُحسب مرة في اليوم.${ch == null ? '' : ' والنسبة تقارن آخر ${_span == 0 ? '7 أيام' : '14 يومًا'} مكتملة بما قبلها.'}',
                          style: TextStyle(fontSize: 12.5, height: 1.7, color: mutedOf(context))),
                    ]),
                  ),
                ),
              const Head('تطبيق بتطبيق'),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Tabs1(_by, _tab, (i) => setState(() => _tab = i))),
              const SizedBox(height: 12),
              if (list.isEmpty)
                Empty(CupertinoIcons.chart_bar, h.statsBusy ? 'تُقرأ الأرقام الآن' : 'لا أرقام بعد', sub: _tab == 1 || _tab == 2 ? 'عدد المسجّلين يظهر بعد ربط التطبيقات بحسابك.' : '')
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Panel(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('${num1(all)} في المجموع', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.4)),
                      const SizedBox(height: 12),
                      for (final a in list)
                        Tap(
                          onTap: () => go(context, AppPage(a)),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Row(children: [
                              AppIcon(a, size: 38),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                  Row(children: [
                                    Expanded(child: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.4))),
                                    if (_tab == 1 && (h.grew(a.id)?.$1 ?? 0) > 0)
                                      Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: Text('+${h.grew(a.id)!.$1}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: toneOf(context)))),
                                    Text(num1(_v(a)), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                                  ]),
                                  const SizedBox(height: 5),
                                  Stack(children: [
                                    Container(height: 7, decoration: BoxDecoration(color: softOf(context), borderRadius: BorderRadius.circular(4))),
                                    TweenAnimationBuilder<double>(
                                        tween: Tween(begin: 0, end: (_v(a)! / top).clamp(.012, 1).toDouble()),
                                        duration: const Duration(milliseconds: 650),
                                        curve: Curves.easeOutCubic,
                                        builder: (_, x, __) => FractionallySizedBox(
                                            alignment: AlignmentDirectional.centerStart, widthFactor: x, child: Container(height: 7, decoration: BoxDecoration(color: toneOf(context), borderRadius: BorderRadius.circular(4))))),
                                  ]),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                    ]),
                  ),
                ),
              if (none.isNotEmpty && list.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: Text(
                      switch (_tab) {
                        3 => 'لا ملف أندرويد منشورًا في GitHub لـ: ${none.map((a) => a.name).join('، ')}. تحميلات المتاجر لا تظهر هنا.',
                        _ => 'لا رقم بعد من: ${none.map((a) => a.name).join('، ')}. بعضها لا يعدّ هذا، وبعضها ينتظر الربط.'
                      },
                      style: TextStyle(fontSize: 12.5, height: 1.75, color: mutedOf(context))),
                ),
              const Head('كل الأرقام'),
              Rows([
                for (final a in h.shown)
                  RowTile(
                      lead: AppIcon(a, size: 38),
                      title: a.name,
                      sub: () {
                        final n = (h.stats[a.id]?.groups ?? const []).fold<int>(0, (x, g) => x + g.items.length);
                        if (h.stats[a.id]?.error.isNotEmpty ?? false) return h.stats[a.id]!.error;
                        return n == 0 ? 'التحميلات والمتجر وآخر بناء' : '${countAr(n, 'رقم', 'رقمان', 'أرقام', 'رقمًا')}، حُدّثت ${ago(h.stats[a.id]!.at)}';
                      }(),
                      onTap: () => go(context, AppPage(a)))
              ]),
            ],
          );
        },
      );
}
