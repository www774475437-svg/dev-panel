import 'package:flutter/material.dart';
import '../theme.dart';
import '../apps_registry.dart';
import '../services/hub_service.dart';
import '../models.dart';
import 'messages_screen.dart';

/// الرئيسية: نظرة سريعة على ما يحتاج ردّه من كل تطبيق.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<HubMessage>>(
        stream: HubService.I.allMessages(),
        builder: (context, snap) {
          final msgs = snap.data ?? const <HubMessage>[];
          final unread = msgs.where((m) => m.unread).length;
          final byApp = <String, int>{};
          for (final m in msgs.where((m) => m.unread)) {
            byApp[m.appId] = (byApp[m.appId] ?? 0) + 1;
          }
          final rows = byApp.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 100),
            children: [
              const Text('لوحة المطوّر',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('كل تطبيقاتك في مكان واحد',
                  style: const TextStyle(fontSize: 14, color: C.sub, fontWeight: FontWeight.w500)),
              const SizedBox(height: 16),
              _TripleCard(unread: unread, linked: kApps.where((a) => a.linked).length),
              const SizedBox(height: 22),
              const Padding(
                padding: EdgeInsets.only(right: 14, bottom: 8),
                child: Text('يحتاج نظرك',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: C.sub)),
              ),
              _Card(
                child: rows.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(18),
                        child: Text('لا رسائل جديدة الآن',
                            style: TextStyle(color: C.sub, fontWeight: FontWeight.w500)))
                    : Column(
                        children: [
                          for (int i = 0; i < rows.length; i++) ...[
                            if (i > 0) const _Sep(),
                            _AppRow(
                              app: kApps.firstWhere((a) => a.id == rows[i].key),
                              count: rows[i].value,
                            ),
                          ]
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TripleCard extends StatelessWidget {
  final int unread, linked;
  const _TripleCard({required this.unread, required this.linked});
  @override
  Widget build(BuildContext context) {
    Widget cell(String n, String l, {Color? c}) => Expanded(
          child: Column(children: [
            Text(digits(n), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: c ?? C.ink)),
            Text(l, style: const TextStyle(fontSize: 13, color: C.sub, fontWeight: FontWeight.w500)),
          ]),
        );
    return _Card(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(children: [
        cell('$unread', 'رسالة جديدة', c: C.gold),
        const _VLine(),
        cell('$linked', 'تطبيق مربوط'),
        const _VLine(),
        cell('${kApps.length}', 'إجمالي التطبيقات'),
      ]),
    );
  }
}

class _AppRow extends StatelessWidget {
  final AppEntry app;
  final int count;
  const _AppRow({required this.app, required this.count});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => MessagesScreen(filter: app.id))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/images/${app.icon}', width: 42, height: 42, fit: BoxFit.cover)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(app.name,
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 26),
            height: 26,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(color: const Color(0xFFF3EBD9), borderRadius: BorderRadius.circular(13)),
            child: Text(digits('$count'),
                style: const TextStyle(color: Color(0xFF7A521C), fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ]),
      ),
    );
  }
}

// ويدجتات مشتركة صغيرة
class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  const _Card({required this.child, this.padding});
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
        child: child,
      );
}

class _Sep extends StatelessWidget {
  const _Sep();
  @override
  Widget build(BuildContext context) =>
      const Padding(padding: EdgeInsets.only(right: 68), child: Divider(height: 1, color: C.line));
}

class _VLine extends StatelessWidget {
  const _VLine();
  @override
  Widget build(BuildContext context) => Container(width: 1, height: 36, color: C.line);
}
