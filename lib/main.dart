import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'theme.dart';
import 'services/hub_service.dart';
import 'screens/home_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/apps_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(); // المشروع الأساسي للّوحة (الدخول بحسابك)
  } catch (_) {}
  await HubService.I.init(); // تهيئة مشاريع التطبيقات المربوطة
  runApp(const DevPanelApp());
}

class DevPanelApp extends StatelessWidget {
  const DevPanelApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'لوحة المطوّر',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      builder: (c, w) => Directionality(textDirection: TextDirection.rtl, child: w!),
      home: const RootShell(),
    );
  }
}

/// الهيكل مع الشريط السفلي الزجاجي (الرئيسية، الرسائل، الإحصائيات، التطبيقات).
class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _i = 0;
  final _pages = const [HomeScreen(), MessagesScreen(), StatsScreen(), AppsScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: _pages[_i],
      extendBody: true,
      bottomNavigationBar: _GlassBar(index: _i, onTap: (v) => setState(() => _i = v)),
    );
  }
}

class _GlassBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _GlassBar({required this.index, required this.onTap});

  static const _items = [
    (Icons.home_rounded, 'الرئيسية'),
    (Icons.forum_rounded, 'الرسائل'),
    (Icons.bar_chart_rounded, 'الإحصائيات'),
    (Icons.grid_view_rounded, 'التطبيقات'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        height: 62,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.82),
          borderRadius: BorderRadius.circular(31),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.10), blurRadius: 22, offset: const Offset(0, 8))],
        ),
        child: Row(
          children: List.generate(_items.length, (v) {
            final on = v == index;
            return Expanded(
              child: GestureDetector(
                onTap: () => onTap(v),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  decoration: BoxDecoration(
                    color: on ? C.goldWash : Colors.transparent,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_items[v].$1, size: 23, color: on ? C.gold : C.sub),
                      const SizedBox(height: 2),
                      Text(_items[v].$2,
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700, color: on ? C.gold : C.sub)),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
