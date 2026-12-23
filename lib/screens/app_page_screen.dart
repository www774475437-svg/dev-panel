import 'package:flutter/material.dart';
import '../theme.dart';
import '../apps_registry.dart';
import '../services/hub_service.dart';
import '../models.dart';
import 'messages_screen.dart';

/// صفحة تطبيق واحد: روابطه، أرقامه، والتحكم فيه من اللوحة.
class AppPageScreen extends StatelessWidget {
  final AppEntry app;
  const AppPageScreen({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _Circle(icon: Icons.chevron_right, onTap: () => Navigator.pop(context)),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset('assets/images/${app.icon}', width: 68, height: 68)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  Row(children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: app.linked ? C.green : const Color(0xFF8C8577), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(app.linked ? 'مربوط' : 'يظهر فقط',
                        style: TextStyle(fontSize: 13, color: app.linked ? C.green : C.sub, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            FutureBuilder<AppStats>(
              future: HubService.I.appStats(app),
              builder: (context, snap) {
                final s = snap.data ?? AppStats(appId: app.id);
                return Container(
                  decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    _stat('${s.members}', 'منضمّ'),
                    const _V(),
                    _stat('${s.unread}', 'رسائل جديدة', c: C.gold),
                    const _V(),
                    _stat('${s.forum}', 'في المنتدى'),
                  ]),
                );
              },
            ),
            const SizedBox(height: 18),
            const Padding(padding: EdgeInsets.only(right: 14, bottom: 8), child: Text('التحكم', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: C.sub))),
            Container(
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                _ctrl(context, Icons.forum_rounded, 'رسائل هذا التطبيق',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MessagesScreen(filter: app.id)))),
                const _Sep(),
                _ctrl(context, Icons.campaign_rounded, 'إعلان للجميع'),
                const _Sep(),
                _ctrl(context, Icons.shield_rounded, 'المشرفون'),
                const _Sep(),
                _ctrl(context, Icons.flag_rounded, 'البلاغات'),
                const _Sep(),
                _ctrl(context, Icons.monitor_heart_rounded, 'فحص الخدمات', trailing: 'يعمل', trailingColor: C.green),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                _ctrl(context, Icons.visibility_off_rounded, 'إخفاء من اللوحة'),
                const _Sep(),
                _ctrl(context, Icons.delete_outline_rounded, 'حذف من اللوحة', color: const Color(0xFFB3261E)),
              ]),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Text('الإخفاء والحذف هنا يخصّان هذه اللوحة فقط، ولا يمسّان التطبيق نفسه ولا بياناته.',
                  style: TextStyle(fontSize: 13, color: C.sub, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String n, String l, {Color? c}) => Expanded(
        child: Column(children: [
          Text(digits(n), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c ?? C.ink)),
          Text(l, style: const TextStyle(fontSize: 13, color: C.sub, fontWeight: FontWeight.w500)),
        ]),
      );

  Widget _ctrl(BuildContext context, IconData icon, String label,
      {String? trailing, Color? trailingColor, Color? color, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
        child: SizedBox(
          height: 50,
          child: Row(children: [
            Icon(icon, size: 22, color: color ?? C.gold),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: color ?? C.ink))),
            if (trailing != null) Text(trailing, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: trailingColor ?? C.sub)),
            if (onTap != null) const Icon(Icons.chevron_left, size: 18, color: Color(0xFFA89F8C)),
          ]),
        ),
      ),
    );
  }
}

class _Sep extends StatelessWidget {
  const _Sep();
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.only(right: 56), child: Divider(height: 1, color: C.line));
}

class _V extends StatelessWidget {
  const _V();
  @override
  Widget build(BuildContext context) => Container(width: 1, height: 36, color: C.line);
}

class _Circle extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Circle({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(width: 46, height: 46, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Icon(icon, color: C.gold)),
      );
}
