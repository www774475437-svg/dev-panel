import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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
    final e = await Hub.I.link(id);
    if (!mounted) return false;
    setState(() {
      _busy = '';
      if (e != null && e.isNotEmpty) _bad[id] = e;
    });
    return e == null || e.isNotEmpty; // closed by him: stop there
  }

  Future<void> _every() async {
    setState(() => _all = true);
    for (final a in Hub.I.canLink) {
      if (Hub.I.linked(a.id)) continue;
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
                          : 'لكل تطبيق قاعدة بيانات مستقلة، فتفتح صفحة جوجل مرة لكل واحد منها. اختر حسابك www774475437 في كل مرة، ولن تتكرر بعد اليوم. كلمة السر تكتبها عند جوجل وحدها، ولا تصل إلى هذا التطبيق.',
                      style: TextStyle(fontSize: 14, height: 1.75, color: mutedOf(context))),
                  if (on < n) ...[const SizedBox(height: 16), Pill(on == 0 ? 'ابدأ الربط' : 'أكمل الباقي', busy: _all, onTap: _busy.isEmpty ? _every : null)],
                ]),
              ),
            ),
            Rows([
              for (final a in h.canLink)
                RowTile(
                  lead: AppIcon(a, size: 42),
                  title: a.name,
                  sub: _bad[a.id] ?? h.errors[a.id] ?? (h.linked(a.id) ? 'مربوط' : 'غير مربوط'),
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
