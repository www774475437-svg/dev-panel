import 'package:flutter/material.dart';
import '../theme.dart';
import '../apps_registry.dart';
import '../services/hub_service.dart';
import '../models.dart';
import 'app_page_screen.dart';

/// الإحصائيات: مجموع كل التطبيقات، ثم تفصيل لكل تطبيق.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  Future<List<AppStats>> _load() async {
    final linked = kApps.where((a) => a.linked && a.statsPath != null);
    return Future.wait(linked.map((a) => HubService.I.appStats(a)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<List<AppStats>>(
        future: _load(),
        builder: (context, snap) {
          final stats = snap.data ?? const <AppStats>[];
          final total = stats.fold<int>(0, (p, s) => p + s.members);
          final active = stats.fold<int>(0, (p, s) => p + s.activeWeek);
          final sorted = [...stats]..sort((a, b) => b.members.compareTo(a.members));
          final max = sorted.isEmpty ? 1 : (sorted.first.members == 0 ? 1 : sorted.first.members);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 100),
            children: [
              const Text('الإحصائيات', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('الأعضاء في كل التطبيقات', style: TextStyle(fontSize: 13, color: C.sub, fontWeight: FontWeight.w500)),
                  Text(digits('$total'), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text('$active نشطون هذا الأسبوع', style: const TextStyle(fontSize: 13, color: C.green, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(height: 18),
              const Padding(
                padding: EdgeInsets.only(right: 14, bottom: 8),
                child: Text('حسب التطبيق', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: C.sub)),
              ),
              Container(
                decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  for (int i = 0; i < sorted.length; i++) ...[
                    if (i > 0) const Padding(padding: EdgeInsets.only(right: 62), child: Divider(height: 1, color: C.line)),
                    _StatRow(s: sorted[i], max: max),
                  ],
                  if (sorted.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(18),
                      child: Text('تظهر الأرقام بعد ربط التطبيقات بمفاتيحها',
                          style: TextStyle(color: C.sub, fontWeight: FontWeight.w500)),
                    ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final AppStats s;
  final int max;
  const _StatRow({required this.s, required this.max});
  @override
  Widget build(BuildContext context) {
    final app = kApps.firstWhere((a) => a.id == s.appId);
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AppPageScreen(app: app))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(9), child: Image.asset('assets/images/${app.icon}', width: 36, height: 36)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (s.members / max).clamp(0.02, 1.0),
                  minHeight: 5, backgroundColor: const Color(0xFFEFEDE7), color: C.goldSoft),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Text(digits('${s.members}'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}
