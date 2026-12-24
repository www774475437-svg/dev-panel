import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/apps.dart';
import '../data/models.dart';
import 'glass.dart';

export 'chart.dart';
export 'glass.dart';

const kRed = Color(0xFFD9403A);
const kAmber = Color(0xFFC77A12);

bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color inkOf(BuildContext c) => dark(c) ? const Color(0xFFF3F5F4) : const Color(0xFF12201C);
Color mutedOf(BuildContext c) => dark(c) ? const Color(0xFF96A19C) : const Color(0xFF66736D);
Color cardOf(BuildContext c) => dark(c) ? const Color(0xFF171B1A) : Colors.white;
Color bgOf(BuildContext c) => dark(c) ? const Color(0xFF090B0A) : const Color(0xFFF1F3F2);
Color toneOf(BuildContext c) => dark(c) ? const Color(0xFF5CC9A3) : const Color(0xFF0B6B50);
Color softOf(BuildContext c) => dark(c) ? const Color(0xFF222826) : const Color(0xFFE9EDEB);
Color lineOf(BuildContext c) => dark(c) ? const Color(0xFF262C2A) : const Color(0xFFE6EAE8);

ThemeData themeOf(Brightness b) {
  final d = b == Brightness.dark;
  final tone = d ? const Color(0xFF5CC9A3) : const Color(0xFF0B6B50), ink = d ? const Color(0xFFF3F5F4) : const Color(0xFF12201C);
  final bg = d ? const Color(0xFF090B0A) : const Color(0xFFF1F3F2);
  final base = ThemeData(brightness: b, useMaterial3: true, fontFamily: 'Plex', colorScheme: ColorScheme.fromSeed(seedColor: tone, brightness: b, primary: tone, surface: bg));
  return base.copyWith(
    scaffoldBackgroundColor: bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink, fontFamily: 'Plex'),
    cupertinoOverrideTheme: CupertinoThemeData(primaryColor: tone),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.iOS: CupertinoPageTransitionsBuilder(), TargetPlatform.linux: CupertinoPageTransitionsBuilder()}),
  );
}

// ------------------------------------------------------------------ words

String num1(num? v) {
  if (v == null) return '—';
  final s = v is int || v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
  return s.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
}

/// A count with its noun as Arabic says it.
String countAr(int n, String one, String two, String few, String many) {
  final r = n % 100;
  if (n == 0) return 'لا $few';
  if (n == 1) return one;
  if (n == 2) return two;
  return r >= 3 && r <= 10 ? '$n $few' : '$n $many';
}

const _months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
const _week = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
String dayAr(DateTime d) => '${d.day} ${_months[d.month - 1]}';
String fullDay(DateTime d) => '${_week[d.weekday - 1]}، ${dayAr(d)}';

String ago(int ms) {
  if (ms <= 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms), n = DateTime.now(), m = n.difference(d).inMinutes;
  if (m < 1) return 'الآن';
  if (m < 60) return 'قبل ${countAr(m, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة')}';
  if (m < 1440) return 'قبل ${countAr(m ~/ 60, 'ساعة', 'ساعتين', 'ساعات', 'ساعة')}';
  final days = DateTime(n.year, n.month, n.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (days == 1) return 'أمس';
  if (days < 7) return _week[d.weekday - 1];
  return d.year == n.year ? dayAr(d) : '${d.day}/${d.month}/${d.year}';
}

String clock(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms), h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${'${d.minute}'.padLeft(2, '0')} ${d.hour < 12 ? 'ص' : 'م'}';
}

// ------------------------------------------------------------------ pieces

/// [over] covers the main bar too (a conversation, which has its own bar for writing).
Future<T?> go<T>(BuildContext c, Widget w, {bool over = false}) => Navigator.of(c, rootNavigator: over).push<T>(CupertinoPageRoute(builder: (_) => w));

class Tap extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap, onLong;
  final String label;
  final double low;
  const Tap({super.key, required this.child, this.onTap, this.onLong, this.label = '', this.low = .97});
  @override
  Widget build(BuildContext context) {
    final w = Semantics(
      button: onTap != null,
      label: label.isEmpty ? null : label,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, onLongPress: onLong, child: child),
    );
    return onTap == null && onLong == null ? w : Pulse(low: low, child: w);
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap});
  @override
  Widget build(BuildContext context) {
    final b = Container(
      padding: padding,
      decoration: BoxDecoration(color: cardOf(context), borderRadius: BorderRadius.circular(24)),
      child: child,
    );
    return onTap == null ? b : Tap(onTap: onTap, child: b);
  }
}

class AppIcon extends StatelessWidget {
  final AppDef a;
  final double size;
  const AppIcon(this.a, {super.key, this.size = 46});
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(size * .235);
    if (a.icon.isNotEmpty) {
      return ClipRRect(borderRadius: r, child: Image.asset('assets/images/${a.icon}', width: size, height: size, fit: BoxFit.cover, cacheWidth: (size * 3).round()));
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: const Color(0xFF1D3A33), borderRadius: r),
      child: Text(a.name.replaceFirst(RegExp('^ال'), '').characters.first, style: TextStyle(color: const Color(0xFFBFE5D6), fontSize: size * .46, fontWeight: FontWeight.w700, height: 1.2)),
    );
  }
}

class Badge1 extends StatelessWidget {
  final int n;
  final Color? color;
  const Badge1(this.n, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 21),
        height: 21,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color ?? kRed, borderRadius: BorderRadius.circular(11)),
        child: Text(n > 99 ? '99+' : '$n', style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.2, fontWeight: FontWeight.w700)),
      );
}

class Head extends StatelessWidget {
  final String title, action;
  final VoidCallback? onTap;
  const Head(this.title, {super.key, this.action = '', this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 10),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.3))),
          if (action.isNotEmpty) Tap(onTap: onTap, child: Padding(padding: const EdgeInsets.all(4), child: Text(action, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: toneOf(context))))),
        ]),
      );
}

class RowTile extends StatelessWidget {
  final IconData? icon;
  final Widget? lead, trail;
  final String title, sub;
  final Color? color;
  final VoidCallback? onTap;
  const RowTile({super.key, this.icon, this.lead, this.trail, required this.title, this.sub = '', this.color, this.onTap});
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(children: [
            if (lead != null) lead!,
            if (icon != null) SizedBox(width: 26, child: Icon(icon, size: 21, color: color ?? toneOf(context))),
            if (icon != null || lead != null) const SizedBox(width: 13),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.4, color: color == kRed ? kRed : null)),
                if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 13, height: 1.55, color: mutedOf(context))),
              ]),
            ),
            const SizedBox(width: 8),
            trail ?? (onTap == null ? const SizedBox() : Icon(CupertinoIcons.chevron_forward, size: 15, color: mutedOf(context).withValues(alpha: .6))),
          ]),
        ),
      );
}

class Rows extends StatelessWidget {
  final List<Widget> children;
  const Rows(this.children, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: cardOf(context), borderRadius: BorderRadius.circular(24)),
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Container(height: 1, margin: const EdgeInsetsDirectional.only(start: 55), color: lineOf(context)),
            children[i],
          ]
        ]),
      );
}

class Pill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool busy, soft, danger;
  const Pill(this.label, {super.key, this.icon, this.onTap, this.busy = false, this.soft = false, this.danger = false});
  @override
  Widget build(BuildContext context) {
    final fg = danger ? kRed : (soft ? inkOf(context) : (dark(context) ? const Color(0xFF07130F) : Colors.white));
    return Tap(
      onTap: busy ? null : onTap,
      child: Opacity(
        opacity: onTap == null && !busy ? .45 : 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: danger ? kRed.withValues(alpha: .1) : (soft ? softOf(context) : toneOf(context)), borderRadius: BorderRadius.circular(16)),
          child: busy
              ? CupertinoActivityIndicator(color: fg)
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
                  Flexible(child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w600, height: 1.35))),
                ]),
        ),
      ),
    );
  }
}

class Empty extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final Widget? action;
  const Empty(this.icon, this.title, {super.key, this.sub = '', this.action});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 60),
        child: Column(children: [
          Icon(icon, size: 38, color: mutedOf(context).withValues(alpha: .55)),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.5)),
          if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(sub, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.7, color: mutedOf(context)))),
          if (action != null) Padding(padding: const EdgeInsets.only(top: 20), child: action),
        ]),
      );
}

/// A page with a large title that scrolls away under glass.
class Page1 extends StatelessWidget {
  final String title;
  final List<Widget> actions, children;
  final Future<void> Function()? onRefresh;
  final bool root;
  final ScrollController? controller;
  const Page1({super.key, required this.title, this.actions = const [], required this.children, this.onRefresh, this.root = false, this.controller});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: CustomScrollView(controller: controller, physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()), slivers: [
          CupertinoSliverNavigationBar(
            transitionBetweenRoutes: false,
            backgroundColor: bgOf(context).withValues(alpha: .72),
            border: null,
            automaticallyImplyLeading: false,
            padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
            leading: root ? null : Tap(low: .88, label: 'رجوع', onTap: () => Navigator.pop(context), child: const CrystalBack()),
            largeTitle: Text(title, style: TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w700, fontSize: 29, height: 1.25, letterSpacing: 0, color: inkOf(context))),
            middle: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w700, fontSize: 17, letterSpacing: 0, color: inkOf(context))),
            alwaysShowMiddle: false,
            trailing: actions.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, children: actions),
          ),
          if (onRefresh != null) CupertinoSliverRefreshControl(onRefresh: onRefresh),
          SliverList.list(children: children),
          SliverToBoxAdapter(child: SizedBox(height: 116 + MediaQuery.paddingOf(context).bottom)),
        ]),
      );
}

/// The sliding lens of «صدى» under the name used in this app.
class Tabs1 extends StatelessWidget {
  final List<String> items;
  final int at;
  final ValueChanged<int> onChanged;
  const Tabs1(this.items, this.at, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) => LensTabs(items: items, selected: at, onChanged: onChanged);
}

class RoundButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool busy;
  const RoundButton(this.icon, this.label, {super.key, this.onTap, this.busy = false});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 9),
        child: busy
            ? const Glass(radius: 19, lifted: false, child: SizedBox(width: 38, height: 38, child: CupertinoActivityIndicator(radius: 8)))
            : Semantics(label: label, button: true, child: GlassCircle(icon, size: 38, onTap: onTap)),
      );
}

/// A number that climbs to its value instead of jumping.
class Climb extends StatelessWidget {
  final num? v;
  final TextStyle style;
  const Climb(this.v, this.style, {super.key});
  @override
  Widget build(BuildContext context) => v == null
      ? Text('—', style: style)
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: v!.toDouble()), duration: const Duration(milliseconds: 750), curve: Curves.easeOutCubic, builder: (_, x, __) => Text(num1(x == v ? v : x.round()), style: style));
}

/// Rows still on their way.
class Ghosts extends StatefulWidget {
  final int n;
  const Ghosts({super.key, this.n = 5});
  @override
  State<Ghosts> createState() => _GhostsState();
}

class _GhostsState extends State<Ghosts> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: softOf(context), borderRadius: BorderRadius.circular(h / 2)));
    return FadeTransition(
      opacity: Tween(begin: .45, end: 1.0).animate(_c),
      child: Rows([
        for (var i = 0; i < widget.n; i++)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: softOf(context), borderRadius: BorderRadius.circular(11))),
              const SizedBox(width: 13),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [bar(110, 12), const SizedBox(height: 10), bar(190, 10)]),
            ]),
          )
      ]),
    );
  }
}

// ------------------------------------------------------------------ the chart

class StatBox extends StatelessWidget {
  final StatGroup g;
  const StatBox(this.g, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Panel(
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(g.title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: mutedOf(context), height: 1.4)),
            const SizedBox(height: 10),
            for (var i = 0; i < g.items.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(children: [
                  Expanded(child: _cell(context, g.items[i])),
                  const SizedBox(width: 12),
                  Expanded(child: i + 1 < g.items.length ? _cell(context, g.items[i + 1]) : const SizedBox()),
                ]),
              ),
            if (g.note.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(g.note, style: TextStyle(fontSize: 12.5, height: 1.7, color: mutedOf(context)))),
          ]),
        ),
      );
  Widget _cell(BuildContext context, Stat s) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Climb(s.value, TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.25, color: s.value == null ? mutedOf(context) : inkOf(context))),
        Text(s.label, style: TextStyle(fontSize: 13, height: 1.5, color: mutedOf(context))),
      ]);
}

// ------------------------------------------------------------------ asking and telling

void toast(BuildContext context, String t, {bool bad = false}) {
  final o = Overlay.of(context, rootOverlay: true);
  late OverlayEntry e;
  e = OverlayEntry(
      builder: (c) => Positioned(
          left: 24,
          right: 24,
          bottom: 116 + MediaQuery.viewInsetsOf(c).bottom,
          child: IgnorePointer(
              child: Center(
                  child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 220),
                      builder: (_, v, ch) => Opacity(opacity: v, child: ch),
                      child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          decoration: BoxDecoration(color: bad ? const Color(0xFF8E2A26) : const Color(0xFF12201C), borderRadius: BorderRadius.circular(18)),
                          child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Plex', decoration: TextDecoration.none, color: Colors.white, fontSize: 14, height: 1.6, fontWeight: FontWeight.w500))))))));
  o.insert(e);
  Future.delayed(Duration(milliseconds: 1800 + t.length * 30), e.remove);
}

Future<bool> sure(BuildContext context, String title, String text, {String yes = 'نعم', bool danger = false}) async =>
    await showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (c) => CupertinoAlertDialog(
        title: Text(title, style: const TextStyle(fontFamily: 'Plex', letterSpacing: 0, height: 1.5)),
        content: Padding(padding: const EdgeInsets.only(top: 6), child: Text(text, style: const TextStyle(fontFamily: 'Plex', letterSpacing: 0, height: 1.6, fontSize: 13.5))),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء', style: TextStyle(fontFamily: 'Plex', letterSpacing: 0))),
          CupertinoDialogAction(isDestructiveAction: danger, isDefaultAction: !danger, onPressed: () => Navigator.pop(c, true), child: Text(yes, style: const TextStyle(fontFamily: 'Plex', letterSpacing: 0))),
        ],
      ),
    ) ??
    false;

/// Asks for a few lines. Null when he goes back.
Future<String?> askText(BuildContext context, String title, {String hint = '', String initial = ''}) {
  final c = TextEditingController(text: initial);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (x) => Padding(
      padding: EdgeInsets.fromLTRB(10, 0, 10, 10 + MediaQuery.viewInsetsOf(x).bottom),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: cardOf(x), borderRadius: BorderRadius.circular(32)),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.4)),
          const SizedBox(height: 12),
          Field1(c, hint, lines: 6, focus: true),
          const SizedBox(height: 14),
          Row(children: [Expanded(child: Pill('احفظ', onTap: () => Navigator.pop(x, c.text))), const SizedBox(width: 10), Expanded(child: Pill('إلغاء', soft: true, onTap: () => Navigator.pop(x)))]),
        ]),
      ),
    ),
  );
}

class Field1 extends StatelessWidget {
  final TextEditingController c;
  final String hint;
  final int lines;
  final bool ltr, focus;
  final ValueChanged<String>? onChanged;
  final Widget? lead;
  const Field1(this.c, this.hint, {super.key, this.lines = 1, this.ltr = false, this.focus = false, this.onChanged, this.lead});
  @override
  Widget build(BuildContext context) => CupertinoTextField(
        controller: c,
        autofocus: focus,
        placeholder: hint,
        minLines: 1,
        maxLines: lines,
        onChanged: onChanged,
        prefix: lead,
        textDirection: ltr ? TextDirection.ltr : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        style: TextStyle(fontFamily: 'Plex', fontSize: 15.5, height: 1.5, letterSpacing: 0, color: inkOf(context)),
        placeholderStyle: TextStyle(fontFamily: 'Plex', fontSize: 15, height: 1.5, letterSpacing: 0, color: mutedOf(context)),
        decoration: BoxDecoration(color: softOf(context), borderRadius: BorderRadius.circular(22)),
      );
}
