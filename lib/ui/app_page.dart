import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/apps.dart';
import '../data/hub.dart';
import 'inbox.dart';
import 'kit.dart';
import 'link_page.dart';
import 'tools.dart';

class AppPage extends StatelessWidget {
  final AppDef a;
  const AppPage(this.a, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, s = h.stats[a.id], o = h.outside[a.id], b = h.bridges[a.id], on = h.linked(a.id);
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
          return Page1(title: a.name, onRefresh: () => h.refresh(force: true), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
              child: Row(children: [
                AppIcon(a, size: 78),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(b == null ? (a.contact.isEmpty ? 'أضفته من اللوحة' : a.contact) : (on ? 'مربوط بحسابك' : 'غير مربوط بعد'),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.5, color: b != null && !on ? kAmber : null)),
                    if (o != null && o.store.isNotEmpty) Text('في متجر أبل: النسخة ${o.store}', style: TextStyle(fontSize: 13.5, height: 1.6, color: mutedOf(context))),
                    if (o?.downloads != null) Text('ملف أندرويد: ${num1(o!.downloads)} تحميل', style: TextStyle(fontSize: 13.5, height: 1.6, color: mutedOf(context))),
                  ]),
                ),
              ]),
            ),
            if (b != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: Row(children: [
                  act(CupertinoIcons.tray_fill, 'الرسائل', n, on ? () => go(context, InboxPage(only: a.id)) : null),
                  act(CupertinoIcons.flag_fill, 'البلاغات', r, on ? () => go(context, ReportsPage(only: a.id)) : null),
                  act(CupertinoIcons.bell_fill, 'إعلان', 0, on && b.hasNotice ? () => go(context, NoticePage(only: a.id)) : null),
                  act(CupertinoIcons.shield_fill, 'المشرفون', 0, on && b.hasHelpers ? () => go(context, HelpersPage(only: a.id)) : null),
                ]),
              ),
              if (!on) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Pill('اربطه بحسابك', icon: CupertinoIcons.link, onTap: () => go(context, const LinkPage()))),
            ],
            if (h.errors[a.id] != null || (s?.error.isNotEmpty ?? false))
              Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 12), child: Text(h.errors[a.id] ?? s!.error, style: const TextStyle(color: kAmber, fontSize: 13.5, height: 1.6, fontWeight: FontWeight.w600))),
            if (s != null && s.days.any((x) => x.v > 0))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(s.daysTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4)), const SizedBox(height: 4), Bars(s.days, key: ValueKey(a.id))])),
              ),
            for (final g in s?.groups ?? const []) StatBox(g),
            const SizedBox(height: 4),
            Rows([
              if (o != null && o.build.isNotEmpty)
                RowTile(
                    icon: o.buildOk == null ? CupertinoIcons.hourglass : (o.buildOk! ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.xmark_circle_fill),
                    color: o.buildOk == false ? kAmber : null,
                    title: o.buildOk == null ? 'يعمل الآن في GitHub' : (o.buildOk! ? 'آخر عمل في GitHub نجح' : 'آخر عمل في GitHub لم ينجح'),
                    sub: ago(o.buildAt),
                    onTap: () => open('https://github.com/$kOwner/${a.repo}/actions')),
              if (o != null && o.storeUrl.isNotEmpty) RowTile(icon: CupertinoIcons.bag_fill, title: 'صفحته في متجر أبل', onTap: () => open(o.storeUrl)),
              if (a.site.isNotEmpty) RowTile(icon: CupertinoIcons.globe, title: 'موقعه', onTap: () => open(a.site)),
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
            ]),
          ]);
        },
      );
}
