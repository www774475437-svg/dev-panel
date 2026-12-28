import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/apps.dart';
import '../data/hub.dart';
import 'kit.dart';

/// Google signs him in to each app once; after that the panel stays in by itself.
class LinkPage extends StatefulWidget {
  const LinkPage({super.key});
  @override
  State<LinkPage> createState() => _LinkPageState();
}

class _LinkPageState extends State<LinkPage> {
  String _busy = '';
  bool _all = false;
  final Map<String, String> _bad = {};

  Future<bool> _one(String id) async {
    setState(() {
      _busy = id;
      _bad.remove(id);
    });
    final b = Hub.I.bridges[id]!;
    String? e;
    if (b.linkKind == 'google') {
      e = await Hub.I.link(id);
    } else {
      final r = await _ask(b.linkKind == 'code', b.app.name);
      e = r == null ? '' : await Hub.I.linkWith(id, mail: r.$1, password: r.$2, code: r.$2);
    }
    if (!mounted) return false;
    setState(() {
      _busy = '';
      if (e != null && e.isNotEmpty) _bad[id] = e;
    });
    return e == null || e.isNotEmpty; // closed by him: stop there
  }

  /// His e-mail and password in that app, or its developer's code: typed by him, here.
  Future<(String, String)?> _ask(bool code, String app) {
    final m = TextEditingController(text: code ? '' : kDevEmail), p = TextEditingController();
    Widget box(TextEditingController c, String hint, {bool hide = false, bool focus = false}) => CupertinoTextField(
          controller: c,
          placeholder: hint,
          obscureText: hide,
          autofocus: focus,
          autocorrect: false,
          enableSuggestions: false,
          textDirection: TextDirection.ltr,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          style: TextStyle(fontFamily: 'Plex', fontSize: 15.5, letterSpacing: 0, color: inkOf(context)),
          placeholderStyle: TextStyle(fontFamily: 'Plex', fontSize: 15, letterSpacing: 0, color: mutedOf(context)),
          decoration: BoxDecoration(color: softOf(context), borderRadius: BorderRadius.circular(18)),
        );
    return showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (x) => Padding(
        padding: EdgeInsets.fromLTRB(10, 0, 10, 10 + MediaQuery.viewInsetsOf(x).bottom),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: cardOf(x), borderRadius: BorderRadius.circular(32)),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('ربط $app', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.4)),
            const SizedBox(height: 6),
            Text(
                code
                    ? 'اكتب رمز المطوّر، وهو الرمز نفسه الذي تفتح به خانة المطوّر في التطبيق. يُحفظ في هذا الجوال وحده.'
                    : 'هذا التطبيق يدخله المطوّر ببريده وكلمة مروره فيه. كلمة المرور تذهب إلى خدمة الدخول عند جوجل وحدها، ولا تُحفظ هنا.',
                style: TextStyle(fontSize: 13.5, height: 1.7, color: mutedOf(x))),
            const SizedBox(height: 14),
            if (!code) ...[box(m, 'البريد'), const SizedBox(height: 10)],
            box(p, code ? 'رمز المطوّر' : 'كلمة المرور', hide: !code, focus: true),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Pill('اربط', onTap: () => Navigator.pop(x, (m.text.trim(), p.text)))),
              const SizedBox(width: 10),
              Expanded(child: Pill('إلغاء', soft: true, onTap: () => Navigator.pop(x))),
            ]),
          ]),
        ),
      ),
    );
  }

  Future<void> _every() async {
    setState(() => _all = true);
    for (final a in Hub.I.canLink) {
      if (Hub.I.linked(a.id) || Hub.I.bridges[a.id]!.linkKind != 'google') continue;
      if (!await _one(a.id) || !mounted) break;
      await Future.delayed(const Duration(milliseconds: 700));
    }
    if (mounted) setState(() => _all = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, n = h.canLink.length, on = h.linkedCount;
          return Page1(title: 'ربط التطبيقات', children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
              child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    Text('$on', style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700, height: 1.2)),
                    Text('  من $n', style: TextStyle(fontSize: 17, color: mutedOf(context), fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    for (var i = 0; i < n; i++)
                      Expanded(child: Container(height: 6, margin: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(color: i < on ? toneOf(context) : softOf(context), borderRadius: BorderRadius.circular(3)))),
                  ]),
                  const SizedBox(height: 14),
                  Text(
                      on == n
                          ? 'كل تطبيقاتك مربوطة، ولن تحتاج إلى الدخول مرة أخرى.'
                          : 'لكل تطبيق قاعدة بيانات مستقلة، فتفتح صفحة جوجل مرة لكل واحد منها. اختر حسابك www774475437 في كل مرة، ولن تتكرر بعد اليوم. وتطبيقان يُربطان بطريقتهما: المس كلًّا منهما في القائمة.',
                      style: TextStyle(fontSize: 14, height: 1.75, color: mutedOf(context))),
                  if (h.canLink.any((a) => !h.linked(a.id) && h.bridges[a.id]!.linkKind == 'google')) ...[const SizedBox(height: 16), Pill(on == 0 ? 'ابدأ الربط' : 'أكمل ما يُربط بجوجل', busy: _all, onTap: _busy.isEmpty ? _every : null)],
                ]),
              ),
            ),
            Rows([
              for (final a in h.canLink)
                RowTile(
                  lead: AppIcon(a, size: 42),
                  title: a.name,
                  sub: _bad[a.id] ?? h.errors[a.id] ?? (h.linked(a.id) ? 'مربوط' : switch (h.bridges[a.id]!.linkKind) { 'mail' => 'يُربط ببريدك وكلمة مرورك فيه', 'code' => 'يُربط برمز المطوّر الذي تكتبه في خانته', _ => 'غير مربوط' }),
                  onTap: _busy.isNotEmpty || _all
                      ? null
                      : () async {
                          if (!h.linked(a.id)) {
                            await _one(a.id);
                            return;
                          }
                          if (await sure(context, 'فكّ الربط', 'لا تظهر رسائل ${a.name} هنا حتى تربطه من جديد. التطبيق نفسه لا يتأثر.', yes: 'فكّ الربط', danger: true)) h.unlink(a.id);
                        },
                  trail: _busy == a.id
                      ? const CupertinoActivityIndicator()
                      : Icon(_bad[a.id] != null || h.errors[a.id] != null ? CupertinoIcons.exclamationmark_circle_fill : (h.linked(a.id) ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle),
                          color: _bad[a.id] != null || h.errors[a.id] != null ? kAmber : (h.linked(a.id) ? toneOf(context) : mutedOf(context).withValues(alpha: .5))),
                )
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Text('بقية التطبيقات لا تحفظ رسائل في قاعدة بيانات، فتظهر منها الأرقام العامة: التحميلات، ونسخة المتجر، وآخر بناء.', style: TextStyle(fontSize: 13, height: 1.75, color: mutedOf(context))),
            ),
          ]);
        },
      );
}
