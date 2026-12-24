import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/hub.dart';
import 'ui/apps_page.dart';
import 'ui/home.dart';
import 'ui/inbox.dart';
import 'ui/kit.dart';
import 'ui/stats_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const PanelApp());
  Hub.I.start();
}

class PanelApp extends StatelessWidget {
  const PanelApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'لوحة المطوّر',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: themeOf(Brightness.light),
        darkTheme: themeOf(Brightness.dark),
        home: const Shell(),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  static final tab = ValueNotifier<int>(0);
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) Hub.I.back();
  }

  static const _items = [
    (CupertinoIcons.house_fill, 'الرئيسية'),
    (CupertinoIcons.tray_fill, 'الرسائل'),
    (CupertinoIcons.chart_bar_alt_fill, 'الإحصائيات'),
    (CupertinoIcons.square_grid_2x2_fill, 'التطبيقات'),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([Hub.I, Shell.tab]),
        builder: (context, _) {
          final at = Shell.tab.value, n = Hub.I.waiting.length + Hub.I.reports.length;
          return Scaffold(
            extendBody: true,
            body: IndexedStack(index: at, children: const [HomePage(), InboxPage(), StatsPage(), AppsPage()]),
            bottomNavigationBar: SafeArea(
              minimum: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: DecoratedBox(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: dark(context) ? .5 : .12), blurRadius: 26, offset: const Offset(0, 8))]),
                  child: Glass(
                    radius: BorderRadius.circular(30),
                    child: SizedBox(
                      height: 66,
                      child: Row(children: [
                        for (var i = 0; i < 4; i++)
                          Expanded(
                            child: Tap(
                              label: _items[i].$2,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Shell.tab.value = i;
                              },
                              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Stack(clipBehavior: Clip.none, children: [
                                  Icon(_items[i].$1, size: 23, color: i == at ? toneOf(context) : mutedOf(context).withValues(alpha: .75)),
                                  if (i == 1 && n > 0) PositionedDirectional(top: -8, end: -15, child: Badge1(n)),
                                ]),
                                const SizedBox(height: 4),
                                Text(_items[i].$2, style: TextStyle(fontSize: 11, height: 1.3, fontWeight: i == at ? FontWeight.w700 : FontWeight.w500, color: i == at ? toneOf(context) : mutedOf(context))),
                              ]),
                            ),
                          )
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
