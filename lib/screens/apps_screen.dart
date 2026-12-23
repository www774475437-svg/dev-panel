import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import '../apps_registry.dart';
import 'app_page_screen.dart';

/// التطبيقات: كلها بأيقوناتها، مع إضافة/إخفاء/حذف من اللوحة (محليًّا لك).
class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});
  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  Set<String> _hidden = {};
  bool _edit = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() => _hidden = (p.getStringList('hidden') ?? []).toSet()));
  }

  Future<void> _toggleHide(String id) async {
    setState(() => _hidden.contains(id) ? _hidden.remove(id) : _hidden.add(id));
    final p = await SharedPreferences.getInstance();
    await p.setStringList('hidden', _hidden.toList());
  }

  @override
  Widget build(BuildContext context) {
    final shown = kApps.where((a) => _edit || !_hidden.contains(a.id)).toList();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 56, 16, 100),
        children: [
          Row(children: [
            const Expanded(child: Text('التطبيقات', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800))),
            TextButton(
              onPressed: () => setState(() => _edit = !_edit),
              child: Text(_edit ? 'تم' : 'تحرير', style: const TextStyle(color: C.gold, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            childAspectRatio: .78,
            children: [
              for (final a in shown) _AppTile(app: a, edit: _edit, hidden: _hidden.contains(a.id), onHide: () => _toggleHide(a.id)),
              _AddTile(),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  final AppEntry app;
  final bool edit, hidden;
  final VoidCallback onHide;
  const _AppTile({required this.app, required this.edit, required this.hidden, required this.onHide});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: edit ? onHide : () => Navigator.push(context, MaterialPageRoute(builder: (_) => AppPageScreen(app: app))),
      child: Column(children: [
        Stack(clipBehavior: Clip.none, children: [
          Opacity(
            opacity: hidden ? .35 : 1,
            child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset('assets/images/${app.icon}', width: 60, height: 60, fit: BoxFit.cover)),
          ),
          Positioned(
            bottom: -2, right: -2,
            child: Container(
              width: 15, height: 15,
              decoration: BoxDecoration(
                color: app.linked ? C.green : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: C.bg, width: 2.5),
                boxShadow: app.linked ? null : [const BoxShadow(color: Color(0xFF8C8577), spreadRadius: -1, blurRadius: 0)],
              ),
            ),
          ),
          if (edit)
            Positioned(
              top: -6, left: -6,
              child: Container(
                width: 22, height: 22,
                decoration: const BoxDecoration(color: C.red, shape: BoxShape.circle),
                child: Icon(hidden ? Icons.add : Icons.remove, size: 15, color: Colors.white),
              ),
            ),
        ]),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(app.name,
              maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.25)),
        ),
      ]),
    );
  }
}

class _AddTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFA89F8C), width: 1.5, style: BorderStyle.solid),
        ),
        child: const Icon(Icons.add, color: Color(0xFF7A521C)),
      ),
      const SizedBox(height: 6),
      const Text('إضافة تطبيق', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF7A521C))),
    ]);
  }
}
