import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/hub.dart';
import 'ui/apps_page.dart';
import 'ui/home.dart';
import 'ui/inbox.dart';
import 'ui/kit.dart';
import 'ui/nav.dart';
import 'ui/search.dart';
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

/// The frame: the pages in the middle, and over them the bar of glass, which stays on every page
/// and folds into a small circle while he reads down.
class Shell extends StatefulWidget {
  const Shell({super.key});

  /// Any page may open a section: Shell.tab.value = 1.
  static final tab = ValueNotifier<int>(0);
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  final _nav = GlobalKey<NavigatorState>();
  final _pages = GlobalKey<_PagesState>();
  bool _small = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Shell.tab.addListener(_moved);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Shell.tab.removeListener(_moved);
    super.dispose();
  }

  void _moved() {
    _nav.currentState?.popUntil((r) => r.isFirst);
    _pages.currentState?.show(Shell.tab.value);
    setState(() => _small = false);
  }

  void _tap(int i) {
    if (i != Shell.tab.value) {
      Shell.tab.value = i;
    } else if (_nav.currentState?.canPop() ?? false) {
      _nav.currentState!.popUntil((r) => r.isFirst);
    } else {
      _pages.currentState?.toTop(i);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) Hub.I.back();
  }

  double _run = 0; // how far the finger went one way
  bool _onScroll(ScrollUpdateNotification n) {
    if (n.metrics.axis != Axis.vertical || n.dragDetails == null) return false;
    final d = n.scrollDelta ?? 0;
    _run = d.sign == _run.sign ? _run + d : d;
    if (!_small && _run > 24 && n.metrics.extentBefore > 60) setState(() => _small = true);
    if (_small && (_run < -16 || n.metrics.extentBefore < 10)) setState(() => _small = false);
    return false;
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (did, _) {
          if (!did) _nav.currentState?.maybePop();
        },
        child: Scaffold(
          extendBody: true,
          resizeToAvoidBottomInset: false,
          body: NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: Navigator(key: _nav, onGenerateRoute: (_) => CupertinoPageRoute(builder: (_) => _Pages(key: _pages))),
          ),
          bottomNavigationBar: SafeArea(
            child: ListenableBuilder(
              listenable: Hub.I,
              builder: (context, _) => NavBar(
                selected: Shell.tab.value,
                badge: Hub.I.waiting.length,
                collapsed: _small,
                onExpand: () => setState(() => _small = false),
                onTap: _tap,
                onAdd: () => _nav.currentState?.push(CupertinoPageRoute(builder: (_) => const SearchPage())),
              ),
            ),
          ),
        ),
      );
}

class _Pages extends StatefulWidget {
  const _Pages({super.key});
  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> with SingleTickerProviderStateMixin {
  int _i = Shell.tab.value;
  final _scroll = [for (var i = 0; i < 4; i++) ScrollController()];
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);

  void show(int i) {
    if (i == _i) return;
    setState(() => _i = i);
    _fade.forward(from: .3);
  }

  void toTop(int i) {
    if (_scroll[i].hasClients) _scroll[i].animateTo(0, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    for (final c in _scroll) {
      c.dispose();
    }
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fade,
        child: IndexedStack(index: _i, children: [HomePage(controller: _scroll[0]), InboxPage(controller: _scroll[1]), StatsPage(controller: _scroll[2]), AppsPage(controller: _scroll[3])]),
      );
}
