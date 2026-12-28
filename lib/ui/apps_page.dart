import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/apps.dart';
import '../data/hub.dart';
import 'app_page.dart';
import 'kit.dart';

class AppsPage extends StatefulWidget {
  final ScrollController? controller;
  const AppsPage({super.key, this.controller});
  @override
  State<AppsPage> createState() => _AppsPageState();
}

class _AppsPageState extends State<AppsPage> {
  bool _edit = false;

  Future<void> _remove(AppDef a) async {
    if (await sure(context, 'حذف ${a.name}', a.custom ? 'يُحذف من اللوحة. التطبيق نفسه وكوده لا يتأثران.' : 'يُحذف من اللوحة وحدها، وتستطيع إعادته من أسفل هذه الصفحة. التطبيق نفسه وكوده لا يتأثران.', yes: 'احذفه', danger: true)) {
      Hub.I.remove(a);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, hid = [for (final a in h.all) if (h.hidden.contains(a.id)) a];
          final w = (MediaQuery.sizeOf(context).width - 32) / 3;
          return Page1(title: 'التطبيقات', root: true, controller: widget.controller, actions: [
            RoundButton(CupertinoIcons.plus, 'أضف تطبيقًا', onTap: () => go(context, const AddPage())),
            Tap(
                onTap: () => setState(() => _edit = !_edit),
                child: Container(
                    height: 38,
                    margin: const EdgeInsetsDirectional.only(start: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _edit ? toneOf(context) : softOf(context), borderRadius: BorderRadius.circular(19)),
                    child: Text(_edit ? 'تمّ' : 'تحرير', style: TextStyle(fontFamily: 'Plex', letterSpacing: 0, fontSize: 14, fontWeight: FontWeight.w600, color: _edit ? (dark(context) ? Colors.black : Colors.white) : inkOf(context))))),
          ], children: [
            if (h.shown.any((a) => h.linkable(a.id))) Padding(padding: const EdgeInsets.fromLTRB(22, 4, 22, 0), child: Text('تُربط بحسابك: رسائل وأرقام ومزايا', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: mutedOf(context)))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Wrap(children: [
                for (final a in h.shown)
                  if (h.linkable(a.id))
                  SizedBox(
                    width: w,
                    height: 142,
                    child: Tap(
                      onTap: _edit ? null : () => go(context, AppPage(a)),
                      child: Column(children: [
                        const SizedBox(height: 8),
                        Stack(clipBehavior: Clip.none, children: [
                          AppIcon(a, size: 74),
                          if (_edit) ...[
                            PositionedDirectional(top: -9, start: -9, child: _mark(CupertinoIcons.minus, kRed, 'احذف ${a.name}', () => _remove(a))),
                            PositionedDirectional(top: -9, end: -9, child: _mark(CupertinoIcons.eye_slash_fill, const Color(0xFF4B5853), 'أخفِ ${a.name}', () => h.hide(a.id, true))),
                          ] else if (h.waitingOf(a.id) > 0)
                            PositionedDirectional(top: -7, end: -7, child: Badge1(h.waitingOf(a.id)))
                          else if (h.linkable(a.id) && !h.linked(a.id))
                            PositionedDirectional(top: -5, end: -5, child: Container(width: 20, height: 20, decoration: BoxDecoration(color: kAmber, shape: BoxShape.circle, border: Border.all(color: bgOf(context), width: 2)), child: const Icon(CupertinoIcons.link, size: 10, color: Colors.white))),
                        ]),
                        const SizedBox(height: 9),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(a.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.4, fontWeight: FontWeight.w600))),
                      ]),
                    ),
                  ),
              ]),
            ),
            if (h.shown.any((a) => !h.linkable(a.id))) Padding(padding: const EdgeInsets.fromLTRB(22, 14, 22, 0), child: Text('بأرقامها العامة: المتجر والتنزيلات وآخر بناء', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: mutedOf(context)))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Wrap(children: [
                for (final a in h.shown)
                  if (!h.linkable(a.id))
                  SizedBox(
                    width: w,
                    height: 142,
                    child: Tap(
                      onTap: _edit ? null : () => go(context, AppPage(a)),
                      child: Column(children: [
                        const SizedBox(height: 8),
                        Stack(clipBehavior: Clip.none, children: [
                          AppIcon(a, size: 74),
                          if (_edit) ...[
                            PositionedDirectional(top: -9, start: -9, child: _mark(CupertinoIcons.minus, kRed, 'احذف ${a.name}', () => _remove(a))),
                            PositionedDirectional(top: -9, end: -9, child: _mark(CupertinoIcons.eye_slash_fill, const Color(0xFF4B5853), 'أخفِ ${a.name}', () => h.hide(a.id, true))),
                          ] else if (h.waitingOf(a.id) > 0)
                            PositionedDirectional(top: -7, end: -7, child: Badge1(h.waitingOf(a.id)))
                          else if (h.linkable(a.id) && !h.linked(a.id))
                            PositionedDirectional(top: -5, end: -5, child: Container(width: 20, height: 20, decoration: BoxDecoration(color: kAmber, shape: BoxShape.circle, border: Border.all(color: bgOf(context), width: 2)), child: const Icon(CupertinoIcons.link, size: 10, color: Colors.white))),
                        ]),
                        const SizedBox(height: 9),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(a.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.4, fontWeight: FontWeight.w600))),
                      ]),
                    ),
                  ),
              ]),
            ),
            if (hid.isNotEmpty) ...[
              const Head('مخفية'),
              Rows([for (final a in hid) RowTile(lead: Opacity(opacity: .55, child: AppIcon(a, size: 38)), title: a.name, trail: _word(context, 'أظهره'), onTap: () => h.hide(a.id, false))]),
            ],
            if (h.gone.isNotEmpty) ...[
              const Head('محذوفة من اللوحة'),
              Rows([for (final a in h.gone) RowTile(lead: Opacity(opacity: .55, child: AppIcon(a, size: 38)), title: a.name, trail: _word(context, 'أعده'), onTap: () => h.bringBack(a.id))]),
            ],
          ]);
        },
      );

  Widget _word(BuildContext c, String t) => Text(t, style: TextStyle(color: toneOf(c), fontWeight: FontWeight.w600, fontSize: 14));
  Widget _mark(IconData i, Color c, String l, VoidCallback f) => Tap(
      label: l, onTap: f, child: Container(width: 30, height: 30, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: bgOf(context), width: 2.5)), child: Icon(i, size: 14, color: Colors.white)));
}

class AddPage extends StatefulWidget {
  const AddPage({super.key});
  @override
  State<AddPage> createState() => _AddPageState();
}

class _AddPageState extends State<AddPage> {
  final _n = TextEditingController(), _r = TextEditingController(), _b = TextEditingController(), _s = TextEditingController();
  @override
  void dispose() {
    for (final c in [_n, _r, _b, _s]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget f(String t, TextEditingController c, String hint, String sub, {bool ltr = true}) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.6)),
            const SizedBox(height: 5),
            Field1(c, hint, ltr: ltr, onChanged: (_) => setState(() {})),
            if (sub.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(4, 5, 4, 0), child: Text(sub, style: TextStyle(fontSize: 12.5, height: 1.6, color: mutedOf(context)))),
          ]),
        );
    return Page1(title: 'أضف تطبيقًا', children: [
      const SizedBox(height: 8),
      f('اسم التطبيق', _n, 'مثل: الشيخ فيصل الحاشدي', '', ltr: false),
      f('مستودعه في GitHub', _r, 'smart-mushaf', 'تظهر منه التحميلات وآخر بناء'),
      f('معرّفه عند أبل، إن كان في المتجر', _b, 'com.abualathari.app', 'تظهر منه نسخة المتجر'),
      f('موقعه، إن وُجد', _s, 'https://', 'يدخل في فحص الخدمات'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Pill('أضفه', onTap: _n.text.trim().isEmpty
            ? null
            : () {
                Hub.I.add(_n.text.trim(), _r.text.trim(), _b.text.trim(), _s.text.trim());
                Navigator.pop(context);
              }),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        child: Text('الرسائل والردود تحتاج إلى ربط يُكتب في كود اللوحة، لأن كل تطبيق يحفظ رسائله بطريقته.', style: TextStyle(fontSize: 13, height: 1.7, color: mutedOf(context))),
      ),
    ]);
  }
}
