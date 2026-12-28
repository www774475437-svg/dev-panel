import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/apps.dart';
import '../data/hub.dart';
import '../data/models.dart';
import 'feature_page.dart';
import 'kit.dart';
import 'link_page.dart';

Widget _needLink(BuildContext context) => Empty(CupertinoIcons.link, 'لم تربط تطبيقاتك بعد', action: Pill('افتح صفحة الربط', onTap: () => go(context, const LinkPage())));

/// One announcement, written once, shown at the top of the apps he picks.
class NoticePage extends StatefulWidget {
  final String only;
  const NoticePage({super.key, this.only = ''});
  @override
  State<NoticePage> createState() => _NoticePageState();
}

class _NoticePageState extends State<NoticePage> {
  final _c = TextEditingController();
  late final List<AppDef> _apps = [for (final a in Hub.I.shown) if (Hub.I.linked(a.id) && Hub.I.bridges[a.id]!.hasNotice && (widget.only.isEmpty || widget.only == a.id)) a];
  final Map<String, String?> _now = {}; // null: could not be read
  late final Set<String> _to = {if (widget.only.isNotEmpty) widget.only};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final a in _apps) {
      _read(a.id);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _read(String id) async {
    String? t;
    try {
      t = await Hub.I.bridges[id]!.notice();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _now[id] = t);
    if (widget.only.isNotEmpty && _c.text.isEmpty && t != null) _c.text = t;
  }

  Future<void> _put(Set<String> to, String text) async {
    final names = [for (final a in _apps) if (to.contains(a.id)) a.name].join('، ');
    if (!await sure(context, text.isEmpty ? 'إزالة الإعلان' : 'نشر الإعلان', text.isEmpty ? 'يُزال من: $names' : 'يراه كل من يفتح: $names\n\n$text', yes: text.isEmpty ? 'أزله' : 'انشره', danger: text.isEmpty)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    final bad = <String>[];
    for (final id in to) {
      final e = await Hub.I.notice(id, text);
      e == null ? _now[id] = text : bad.add('${Hub.I.app(id).name}: $e');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    toast(context, bad.isEmpty ? (text.isEmpty ? 'أُزيل الإعلان' : 'نُشر الإعلان') : bad.join('\n'), bad: bad.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) => Page1(title: 'إعلان في تطبيقاتك', children: _apps.isEmpty
      ? [_needLink(context)]
      : [
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 14), child: Field1(_c, 'اكتب الإعلان', lines: 7, onChanged: (_) => setState(() {}))),
          Rows([
            for (final a in _apps)
              RowTile(
                lead: AppIcon(a, size: 38),
                title: a.name,
                sub: !_now.containsKey(a.id) ? 'يُقرأ…' : (_now[a.id] == null ? 'تعذّرت قراءة إعلانه الحالي' : (_now[a.id]!.isEmpty ? 'لا إعلان فيه الآن' : 'فيه الآن: ${_now[a.id]}')),
                onTap: () => setState(() => _to.contains(a.id) ? _to.remove(a.id) : _to.add(a.id)),
                trail: Icon(_to.contains(a.id) ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle, color: _to.contains(a.id) ? toneOf(context) : mutedOf(context).withValues(alpha: .5)),
              )
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(children: [
              Expanded(child: Pill('انشره', busy: _busy, onTap: _to.isEmpty || _c.text.trim().isEmpty ? null : () => _put({..._to}, _c.text.trim()))),
              const SizedBox(width: 10),
              Expanded(child: Pill('أزل الإعلان', soft: true, onTap: _busy || !_to.any((x) => (_now[x] ?? '').isNotEmpty) ? null : () => _put({for (final x in _to) if ((_now[x] ?? '').isNotEmpty) x}, ''))),
            ]),
          ),
          if (_apps.any((a) => a.id == 'ledger' || a.id == 'chroma'))
            Padding(padding: const EdgeInsets.fromLTRB(24, 14, 24, 0), child: Text('كل تطبيق يعرضه بطريقته: بعضها يثبّته أعلى الصفحة، وبعضها يعرضه مرة واحدة لكل شخص.', style: TextStyle(fontSize: 13, height: 1.7, color: mutedOf(context)))),
        ]);
}

class HelpersPage extends StatefulWidget {
  final String only;
  const HelpersPage({super.key, this.only = ''});
  @override
  State<HelpersPage> createState() => _HelpersPageState();
}

class _HelpersPageState extends State<HelpersPage> {
  late final List<AppDef> _apps = [for (final a in Hub.I.shown) if (Hub.I.linked(a.id) && Hub.I.bridges[a.id]!.hasHelpers && (widget.only.isEmpty || widget.only == a.id)) a];
  final Map<String, List<Helper>?> _l = {};

  @override
  void initState() {
    super.initState();
    for (final a in _apps) {
      _read(a.id);
    }
  }

  Future<void> _read(String id) async {
    List<Helper>? l;
    try {
      l = await Hub.I.bridges[id]!.helpers();
    } catch (_) {}
    if (mounted) setState(() => _l[id] = l);
  }

  Future<void> _drop(AppDef a, Helper x) async {
    if (a.id == 'muntaqayat') return toast(context, 'مشرفو منتقيات الشعر تُعدّل صلاحياتهم من خانة المطوّر فيه، لأنها محفوظة هناك مع مواعيدها.');
    if (!await sure(context, 'إنهاء إشراف ${x.name}', 'تُسحب صلاحياته في ${a.name} الآن.', yes: 'أنهِ الإشراف', danger: true)) return;
    String? e;
    try {
      await Hub.I.bridges[a.id]!.dropHelper(x);
    } catch (_) {
      e = 'تعذّر الحذف.';
    }
    if (!mounted) return;
    toast(context, e ?? 'انتهى إشرافه', bad: e != null);
    _read(a.id);
  }

  @override
  Widget build(BuildContext context) => Page1(title: 'المشرفون', children: _apps.isEmpty
      ? [_needLink(context)]
      : [
          for (final a in _apps) ...[
            Head(a.name),
            Rows([
              if (!_l.containsKey(a.id))
                const RowTile(title: 'يُقرأ…')
              else if (_l[a.id] == null)
                RowTile(icon: CupertinoIcons.arrow_clockwise, title: 'تعذّرت القراءة، أعد المحاولة', onTap: () => _read(a.id))
              else if (_l[a.id]!.isEmpty)
                const RowTile(title: 'لا مشرفين')
              else
                for (final x in _l[a.id]!) RowTile(icon: CupertinoIcons.shield_fill, title: x.name.isEmpty ? x.id : x.name, sub: x.role, onTap: () => _drop(a, x)),
            ]),
          ],
          Padding(padding: const EdgeInsets.fromLTRB(24, 16, 24, 0), child: Text('المس اسمًا لتنهي إشرافه. إضافة مشرف جديد تبقى من خانة المطوّر في التطبيق نفسه، لأن لكل تطبيق صلاحياته.', style: TextStyle(fontSize: 13, height: 1.7, color: mutedOf(context)))),
        ]);
}

class HealthPage extends StatefulWidget {
  const HealthPage({super.key});
  @override
  State<HealthPage> createState() => _HealthPageState();
}

class _HealthPageState extends State<HealthPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => Hub.I.check());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, busy = h.doors.any((d) => h.health[d.$3] == null), bad = h.doors.where((d) => h.health[d.$3] == false).length;
          return Page1(title: 'فحص الخدمات', actions: [RoundButton(CupertinoIcons.arrow_clockwise, 'افحص', busy: busy, onTap: h.check)], children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                child: Text(busy ? 'يفحصها الآن…' : (bad == 0 ? 'كلها تعمل' : '${countAr(bad, 'خدمة واحدة', 'خدمتان', 'خدمات', 'خدمة')} لا تستجيب'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: !busy && bad > 0 ? kRed : mutedOf(context)))),
            Rows([
              for (final d in h.doors)
                RowTile(
                  lead: AppIcon(h.app(d.$1), size: 34),
                  title: d.$2,
                  trail: h.health[d.$3] == null
                      ? const CupertinoActivityIndicator()
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(h.health[d.$3]! ? 'يعمل' : 'لا يستجيب', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: h.health[d.$3]! ? toneOf(context) : kRed)),
                          const SizedBox(width: 6),
                          Icon(h.health[d.$3]! ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.xmark_circle_fill, size: 18, color: h.health[d.$3]! ? toneOf(context) : kRed),
                        ]),
                )
            ]),
          ]);
        },
      );
}

/// Every app with what it has of its own, in one list.
class AllFeaturesPage extends StatelessWidget {
  const AllFeaturesPage({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, apps = [for (final a in h.shown) if ((h.bridges[a.id]?.features ?? const []).isNotEmpty) a];
          return Page1(title: 'مزايا التطبيقات', children: [
            for (final a in apps) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
                child: Row(children: [
                  AppIcon(a, size: 30),
                  const SizedBox(width: 10),
                  Expanded(child: Text(a.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3))),
                  if (!h.linked(a.id)) Tap(onTap: () => go(context, const LinkPage()), child: Text('اربطه', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: toneOf(context)))),
                ]),
              ),
              Opacity(
                opacity: h.linked(a.id) ? 1 : .45,
                child: Rows([for (final f in h.bridges[a.id]!.features) RowTile(icon: featureIcon(f.icon), title: f.title, sub: f.sub, onTap: h.linked(a.id) ? () => go(context, FeaturePage(a, f)) : null)]),
              ),
            ],
          ]);
        },
      );
}
