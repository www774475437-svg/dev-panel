import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/hub.dart';
import '../main.dart';
import 'app_page.dart';
import 'inbox.dart';
import 'kit.dart';
import 'link_page.dart';
import 'tools.dart';

class HomePage extends StatelessWidget {
  final ScrollController? controller;
  const HomePage({super.key, this.controller});
  @override
  Widget build(BuildContext context) {
    final h = Hub.I;
    return ListenableBuilder(
      listenable: h,
      builder: (context, _) {
        final wait = h.waiting, left = h.canLink.length - h.linkedCount, sheikh = h.threads.where((t) => t.forSheikh && h.waits(t)).length;
        return Page1(
          title: 'لوحة المطوّر',
          root: true,
          controller: controller,
          onRefresh: () => h.refresh(force: true),
          actions: [RoundButton(CupertinoIcons.arrow_clockwise, 'حدّث', busy: h.loading || h.statsBusy, onTap: () => h.refresh(force: true))],
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 14), child: Text(fullDay(DateTime.now()), style: TextStyle(fontSize: 14.5, color: mutedOf(context), height: 1.4))),
            // ignore: prefer_const_constructors
            _Hero(),
            if (h.started && left > 0) _LinkCard(left),
            Head('ينتظرون ردّك', action: wait.isEmpty ? '' : 'كل الرسائل', onTap: () => Shell.tab.value = 1),
            if (wait.isEmpty)
              Rows([
                RowTile(
                    icon: h.linkedCount == 0 ? CupertinoIcons.link : CupertinoIcons.checkmark_circle_fill,
                    title: h.linkedCount == 0 ? 'اربط تطبيقاتك لتظهر رسائلها' : 'لا أحد ينتظر',
                    sub: h.linkedCount == 0 ? '' : 'أجبت عن كل ما في ${countAr(h.linkedCount, 'التطبيق المربوط', 'التطبيقين المربوطين', 'تطبيقات مربوطة', 'تطبيقًا مربوطًا')}.',
                    onTap: h.linkedCount == 0 ? () => go(context, const LinkPage()) : null)
              ])
            else
              Rows([for (final t in wait.take(4)) ThreadTile(t)]),
            if (h.linkedCount > 0) const _Desk(),
            const Head('التحكّم'),
            Rows([
              RowTile(
                  icon: CupertinoIcons.flag_fill,
                  title: 'البلاغات',
                  trail: h.reports.isEmpty ? Text('لا شيء', style: TextStyle(color: mutedOf(context), fontSize: 14)) : Badge1(h.reports.length),
                  onTap: () => go(context, const ReportsPage())),
              if (sheikh > 0)
                RowTile(icon: CupertinoIcons.question_circle_fill, title: 'أسئلة تنتظر المشايخ', trail: Badge1(sheikh, color: kAmber), onTap: () {
                  InboxPage.want.value = 3;
                  Shell.tab.value = 1;
                }),
              RowTile(icon: CupertinoIcons.square_stack_3d_up_fill, title: 'مزايا التطبيقات', sub: 'القرّاء والأعطال والطلبات والسجلات، لكل تطبيق ما يخصّه', onTap: () => go(context, const AllFeaturesPage())),
              RowTile(icon: CupertinoIcons.bell_fill, title: 'إعلان في تطبيقاتك', sub: 'تكتبه مرة، ويظهر في التطبيقات التي تختارها', onTap: () => go(context, const NoticePage())),
              RowTile(icon: CupertinoIcons.shield_fill, title: 'المشرفون', sub: 'كل من أعطيته صلاحية في تطبيقاتك', onTap: () => go(context, const HelpersPage())),
              RowTile(icon: CupertinoIcons.waveform_path_ecg, title: 'فحص الخدمات', sub: 'المواقع والخوادم وقواعد البيانات', onTap: () => go(context, const HealthPage())),
              RowTile(icon: CupertinoIcons.link, title: 'ربط التطبيقات', trail: Text('${h.linkedCount} من ${h.canLink.length}', style: TextStyle(color: mutedOf(context), fontSize: 14)), onTap: () => go(context, const LinkPage())),
            ]),
            Head('تطبيقاتك', action: 'الكل', onTap: () => Shell.tab.value = 3),
            SizedBox(
              height: 112,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                for (final a in h.shown)
                  Tap(
                    onTap: () => go(context, AppPage(a)),
                    child: SizedBox(
                      width: 84,
                      child: Column(children: [
                        const SizedBox(height: 4),
                        Stack(clipBehavior: Clip.none, children: [
                          AppIcon(a, size: 60),
                          if (h.waitingOf(a.id) > 0) PositionedDirectional(top: -6, end: -6, child: Badge1(h.waitingOf(a.id))),
                        ]),
                        const SizedBox(height: 7),
                        Text(a.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, height: 1.35, fontWeight: FontWeight.w500)),
                      ]),
                    ),
                  )
              ]),
            ),
          ],
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();
  @override
  Widget build(BuildContext context) {
    final h = Hub.I, d = h.opens(), today = h.sum((s) => s.activeDay);
    const pale = Color(0xFFB9D8CC);
    Widget small(String l, num? v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Climb(v, const TextStyle(color: Colors.white, fontSize: 20, height: 1.3, fontWeight: FontWeight.w700)),
            Text(l, style: const TextStyle(color: pale, fontSize: 12.5, height: 1.5)),
          ]),
        );
    return Tap(
      onTap: () => Shell.tab.value = 2,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        decoration: BoxDecoration(color: const Color(0xFF0C3B2E), borderRadius: BorderRadius.circular(28)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('فتحوا تطبيقاتك اليوم', style: TextStyle(color: pale, fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500)),
          Climb(today, const TextStyle(color: Colors.white, fontSize: 50, height: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (d.any((x) => x.v > 0)) Bars(d, height: 74, quiet: true, tone: const Color(0xFF7FE0BC), idle: const Color(0xFF28604F), words: pale),
          Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 16), color: Colors.white.withValues(alpha: .12)),
          Row(children: [
            small('المسجّلون', h.sum((s) => s.users)),
            small('جدد هذا الأسبوع', h.sum((s) => s.newWeek)),
            small('تنزيل ملف أندرويد', h.downloads),
          ]),
        ]),
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  final int left;
  const _LinkCard(this.left);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('بقي أن تدخل بحسابك', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.4)),
            const SizedBox(height: 4),
            Text(
                'الأرقام المفتوحة تظهر الآن. أما الرسائل والبلاغات وعدد المسجّلين فلا تفتحها قواعد تطبيقاتك إلا لحسابك في جوجل، وبقي منها ${countAr(left, 'تطبيق واحد', 'تطبيقان', 'تطبيقات', 'تطبيقًا')}.',
                style: TextStyle(fontSize: 14, height: 1.7, color: mutedOf(context))),
            const SizedBox(height: 14),
            Pill('اربط تطبيقاتي', icon: CupertinoIcons.link, onTap: () => go(context, const LinkPage())),
          ]),
        ),
      );
}

/// What he did with the letters: how many he answered, and what he set aside to come back to.
class _Desk extends StatelessWidget {
  const _Desk();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, back = h.threads.where((t) => h.follow.contains(t.id)).length;
          Widget box(String l, int v, int tab) => Expanded(
                child: Tap(
                  onTap: () {
                    InboxPage.want.value = tab;
                    Shell.tab.value = 1;
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(color: cardOf(context), borderRadius: BorderRadius.circular(22)),
                    child: Column(children: [
                      Climb(v, TextStyle(fontSize: 22, height: 1.25, fontWeight: FontWeight.w700, color: inkOf(context))),
                      Text(l, style: TextStyle(fontSize: 12.5, height: 1.5, color: mutedOf(context))),
                    ]),
                  ),
                ),
              );
          return Padding(
            padding: const EdgeInsets.fromLTRB(11, 12, 11, 0),
            child: Row(children: [box('رددتَ اليوم', h.sentToday, 1), box('رددتَ في 7 أيام', h.sentWeek, 1), box('للمتابعة', back, 2)]),
          );
        },
      );
}
