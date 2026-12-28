import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/apps.dart';
import '../data/hub.dart';
import 'feature_page.dart';
import 'inbox.dart';
import 'kit.dart';
import 'link_page.dart';
import 'tools.dart';

/// Everything about one app, in four leaves: a glance, all its numbers, what it has of its own, and its doors.
class AppPage extends StatefulWidget {
  final AppDef a;
  const AppPage(this.a, {super.key});
  @override
  State<AppPage> createState() => _AppPageState();
}

class _AppPageState extends State<AppPage> {
  int _tab = 0;
  AppDef get a => widget.a;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, s = h.stats[a.id], o = h.outside[a.id], b = h.bridges[a.id], on = h.linked(a.id);
          final feats = b?.features ?? const [];
          final tabs = [(0, 'نظرة'), if ((s?.groups ?? const []).isNotEmpty) (1, 'الأرقام'), if (feats.isNotEmpty) (2, 'المزايا'), (3, 'روابط')];
          if (!tabs.any((t) => t.$1 == _tab)) _tab = 0;
          final n = h.threadsOf(a.id).where(h.waits).length, r = h.reportsOf(a.id).length;
          void open(String u) => launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);

          Widget act(IconData i, String t, int badge, VoidCallback? f) => Expanded(
                child: Tap(
                  onTap: f,
                  child: Opacity(
                    opacity: f == null ? .4 : 1,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(color: cardOf(context), borderRadius: BorderRadius.circular(20)),
                      child: Column(children: [
                        Stack(clipBehavior: Clip.none, children: [Icon(i, size: 23, color: toneOf(context)), if (badge > 0) PositionedDirectional(top: -8, end: -16, child: Badge1(badge))]),
                        const SizedBox(height: 6),
                        Text(t, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.3)),
                      ]),
                    ),
                  ),
                ),
              );

          final heads = [
            if (s?.users != null) ('المسجّلون', s!.users!),
            if (s?.activeDay != null) ('فتحوه اليوم', s!.activeDay!),
            if (s?.newWeek != null) ('جدد الأسبوع', s!.newWeek!),
            if (s?.activeWeek != null) ('نشطون في 7 أيام', s!.activeWeek!),
            if (o?.downloads != null) ('تنزيل ملف أندرويد', o!.downloads!),
          ];

          final glance = <Widget>[
            if (b != null && b.usesFire)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(children: [
                  act(CupertinoIcons.tray_fill, 'الرسائل', n, on ? () => go(context, InboxPage(only: a.id)) : null),
                  act(CupertinoIcons.flag_fill, 'البلاغات', r, on ? () => go(context, ReportsPage(only: a.id)) : null),
                  act(CupertinoIcons.bell_fill, 'إعلان', 0, on && b.hasNotice ? () => go(context, NoticePage(only: a.id)) : null),
                  act(CupertinoIcons.shield_fill, 'المشرفون', 0, on && b.hasHelpers ? () => go(context, HelpersPage(only: a.id)) : null),
                ]),
              ),
            if (b != null && !on)
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Pill('اربطه بحسابك', icon: CupertinoIcons.link, onTap: () => go(context, const LinkPage()))),
            if (heads.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 0, 11, 12),
                child: Wrap(children: [
                  for (final x in heads)
                    FractionallySizedBox(
                      widthFactor: heads.length == 1 ? 1 : .5,
                      child: Container(
                        margin: const EdgeInsets.all(5),
                        padding: const EdgeInsets.fromLTRB(16, 13, 16, 12),
                        decoration: BoxDecoration(color: cardOf(context), borderRadius: BorderRadius.circular(22)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Climb(x.$2, TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.25, color: inkOf(context))),
                          Text(x.$1, style: TextStyle(fontSize: 13, height: 1.5, color: mutedOf(context))),
                        ]),
                      ),
                    )
                ]),
              ),
            if (s != null && s.days.any((x) => x.v > 0))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(s.daysTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4)), const SizedBox(height: 4), Bars(s.days, key: ValueKey(a.id))])),
              ),
            if (feats.isNotEmpty && on) ...[
              Head('من مزاياه', action: 'الكل', onTap: () => setState(() => _tab = 2)),
              Rows([for (final f in feats.take(3)) RowTile(icon: featureIcon(f.icon), title: f.title, sub: f.sub, onTap: () => go(context, FeaturePage(a, f)))]),
            ],
            if (heads.isEmpty && (s == null || s.groups.isEmpty) && b == null)
              Padding(padding: const EdgeInsets.fromLTRB(24, 4, 24, 0), child: Text('هذا التطبيق لا يحفظ أرقامًا يمكن قراءتها من هنا. يظهر له ما في «روابط»: آخر بناء، وصفحة المتجر، والكود.', style: TextStyle(fontSize: 13.5, height: 1.75, color: mutedOf(context)))),
          ];

          final body = switch (_tab) {
            1 => [for (final g in s?.groups ?? const []) StatBox(g), if (s != null && s.at > 0) Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 0), child: Text('قُرئت ${ago(s.at)}', style: TextStyle(fontSize: 12.5, color: mutedOf(context))))],
            2 => [
                if (!on) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Pill('اربطه لتفتح مزاياه', icon: CupertinoIcons.link, onTap: () => go(context, const LinkPage()))),
                Opacity(
                  opacity: on ? 1 : .45,
                  child: Rows([for (final f in feats) RowTile(icon: featureIcon(f.icon), title: f.title, sub: f.sub, onTap: on ? () => go(context, FeaturePage(a, f)) : null)]),
                ),
              ],
            3 => [
                Rows([
                  if (o != null && o.build.isNotEmpty)
                    RowTile(
                        icon: o.buildOk == null ? CupertinoIcons.hourglass : (o.buildOk! ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.xmark_circle_fill),
                        color: o.buildOk == false ? kAmber : null,
                        title: o.buildOk == null ? 'يعمل الآن في GitHub' : (o.buildOk! ? 'آخر عمل في GitHub نجح' : 'آخر عمل في GitHub لم ينجح'),
                        sub: ago(o.buildAt),
                        onTap: () => open('https://github.com/$kOwner/${a.repo}/actions')),
                  if (o != null && o.storeUrl.isNotEmpty) RowTile(icon: CupertinoIcons.bag_fill, title: 'صفحته في متجر أبل', sub: 'النسخة ${o.store}', onTap: () => open(o.storeUrl)),
                  if (o != null && o.tag.isNotEmpty) RowTile(icon: CupertinoIcons.arrow_down_circle_fill, title: 'آخر نسخة أندرويد في GitHub', sub: o.tag, onTap: () => open('https://github.com/$kOwner/${a.repo}/releases')),
                  if (a.site.isNotEmpty) RowTile(icon: CupertinoIcons.globe, title: 'موقعه', sub: a.site.replaceFirst('https://', ''), onTap: () => open(a.site)),
                  if (a.repo.isNotEmpty) RowTile(icon: CupertinoIcons.chevron_left_slash_chevron_right, title: 'كوده في GitHub', onTap: () => open('https://github.com/$kOwner/${a.repo}')),
                  RowTile(
                      icon: CupertinoIcons.eye_slash_fill,
                      title: h.hidden.contains(a.id) ? 'أظهره في اللوحة' : 'أخفه من اللوحة',
                      sub: 'لا يغيّر شيئًا في التطبيق نفسه',
                      onTap: () {
                        final v = !h.hidden.contains(a.id);
                        h.hide(a.id, v);
                        toast(context, v ? 'أُخفي، وتجده أسفل صفحة التطبيقات' : 'ظهر');
                      }),
                ])
              ],
            _ => glance,
          };

          return Page1(title: a.name, onRefresh: () => h.refresh(force: true), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Row(children: [
                AppIcon(a, size: 72),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(b == null ? (a.contact.isEmpty ? 'أرقامه العامة فقط' : a.contact) : (on ? 'مربوط' : 'غير مربوط بعد'),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.5, color: b != null && !on ? kAmber : (on ? toneOf(context) : null))),
                    if (o != null && o.store.isNotEmpty) Text('في متجر أبل: النسخة ${o.store}', style: TextStyle(fontSize: 13.5, height: 1.6, color: mutedOf(context))),
                    if (s != null && s.at > 0) Text('أرقامه قُرئت ${ago(s.at)}', style: TextStyle(fontSize: 13.5, height: 1.6, color: mutedOf(context))),
                  ]),
                ),
              ]),
            ),
            if (tabs.length > 1) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Tabs1([for (final t in tabs) t.$2], tabs.indexWhere((t) => t.$1 == _tab), (i) => setState(() => _tab = tabs[i].$1))),
            if (h.errors[a.id] != null || (s?.error.isNotEmpty ?? false))
              Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 12), child: Text(h.errors[a.id] ?? s!.error, style: const TextStyle(color: kAmber, fontSize: 13.5, height: 1.6, fontWeight: FontWeight.w600))),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              layoutBuilder: (cur, old) => Stack(alignment: Alignment.topCenter, children: [...old, if (cur != null) cur]),
              child: Column(key: ValueKey(_tab), crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
            ),
          ]);
        },
      );
}
