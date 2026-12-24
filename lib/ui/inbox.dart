import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/hub.dart';
import '../data/models.dart';
import 'kit.dart';
import 'link_page.dart';
import 'search.dart' show plain;

/// Where a conversation stands, in a word, a colour and a mark.
(String, Color, IconData) stateOf(BuildContext c, Thread t) {
  final h = Hub.I;
  if (h.closed(t)) return ('أنهيتَها بلا ردّ', mutedOf(c), CupertinoIcons.minus_circle_fill);
  if (t.waiting && t.forSheikh) return ('ينتظر جواب الشيخ', kAmber, CupertinoIcons.clock_fill);
  if (t.openedOnly) return ('قرأتَها ولم تردّ', kRed, CupertinoIcons.exclamationmark_circle_fill);
  if (t.waiting) return ('ينتظر ردّك', kRed, CupertinoIcons.clock_fill);
  if (!t.answered) return ('', mutedOf(c), CupertinoIcons.circle);
  final who = t.forSheikh ? 'أُجيب' : (t.by.isEmpty ? 'رددتَ عليه' : 'ردّ عليه ${t.by}');
  return ([who, if (t.answeredAt > 0) ago(t.answeredAt)].join(' ') + (t.read == true ? '، وقرأه' : ''), toneOf(c), t.read == true ? CupertinoIcons.checkmark_seal_fill : CupertinoIcons.checkmark_circle_fill);
}

/// What may be done with a conversation, out of a long press or its «…» button.
Future<void> threadMenu(BuildContext context, Thread t, Offset at) async {
  final h = Hub.I;
  final v = await showGlassMenu<String>(context, at, [
    MenuItem('pin', h.pins.contains(t.id) ? 'أزل التثبيت' : 'ثبّتها في الأعلى', h.pins.contains(t.id) ? CupertinoIcons.pin_slash : CupertinoIcons.pin),
    MenuItem('follow', h.follow.contains(t.id) ? 'أزلها من المتابعة' : 'أعود إليها لاحقًا', CupertinoIcons.bookmark),
    if (t.waiting && t.app != 'ledger') MenuItem('done', h.closed(t) ? 'أعدها إلى المنتظرة' : 'أنهها بلا ردّ', h.closed(t) ? CupertinoIcons.arrow_uturn_right : CupertinoIcons.checkmark_circle),
    MenuItem('note', h.notes[t.id] == null ? 'اكتب ملاحظة لك' : 'عدّل ملاحظتك', CupertinoIcons.pencil),
    const MenuItem('copy', 'انسخ آخر رسالة', CupertinoIcons.doc_on_doc),
  ]);
  if (v == null || !context.mounted) return;
  switch (v) {
    case 'pin':
      h.pin(t);
    case 'follow':
      h.toFollow(t);
      toast(context, h.follow.contains(t.id) ? 'تجدها في «للمتابعة»' : 'أُزيلت من المتابعة');
    case 'done':
      final on = !h.closed(t);
      h.finish(t, on);
      toast(context, on ? 'خرجت من المنتظرة، وتعود إن كتب من جديد' : 'عادت إلى المنتظرة');
    case 'note':
      final x = await askText(context, 'ملاحظة لك وحدك', hint: 'لا يراها صاحب الرسالة', initial: h.notes[t.id] ?? '');
      if (x != null) h.note(t, x);
    case 'copy':
      Clipboard.setData(ClipboardData(text: t.last));
      toast(context, 'نُسخت');
  }
}

class ThreadTile extends StatelessWidget {
  final Thread t;
  const ThreadTile(this.t, {super.key});
  @override
  Widget build(BuildContext context) {
    final h = Hub.I, a = h.app(t.app), st = stateOf(context, t), hot = h.waits(t), draft = h.drafts[t.id];
    return Builder(
      builder: (c) => Tap(
        onTap: () => go(context, ChatPage(t), over: true),
        onLong: () {
          final b = c.findRenderObject() as RenderBox;
          threadMenu(context, t, b.localToGlobal(b.size.center(Offset.zero)));
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppIcon(a, size: 46),
            const SizedBox(width: 13),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (h.pins.contains(t.id)) Padding(padding: const EdgeInsetsDirectional.only(end: 5), child: Icon(CupertinoIcons.pin_fill, size: 13, color: mutedOf(context))),
                  Expanded(child: Text(t.name.isEmpty ? 'بلا اسم' : t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, height: 1.4, fontWeight: hot ? FontWeight.w700 : FontWeight.w600))),
                  const SizedBox(width: 8),
                  Text(ago(t.at), style: TextStyle(fontSize: 12, color: mutedOf(context))),
                ]),
                if (draft != null)
                  Text.rich(TextSpan(children: [const TextSpan(text: 'مسودة: ', style: TextStyle(color: kAmber, fontWeight: FontWeight.w600)), TextSpan(text: draft)]),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.55, color: mutedOf(context)))
                else
                  Text(t.last, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.55, color: hot ? inkOf(context) : mutedOf(context))),
                const SizedBox(height: 3),
                Row(children: [
                  if (st.$1.isNotEmpty) ...[
                    Icon(st.$3, size: 14, color: st.$2),
                    const SizedBox(width: 4),
                    Text(st.$1, style: TextStyle(fontSize: 12.3, height: 1.5, fontWeight: FontWeight.w600, color: st.$2)),
                  ],
                  if (t.tag.isNotEmpty && !t.forSheikh) Flexible(child: Text('  ·  ${t.tag}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.3, height: 1.5, color: mutedOf(context)))),
                  if (h.follow.contains(t.id)) Padding(padding: const EdgeInsetsDirectional.only(start: 6), child: Icon(CupertinoIcons.bookmark_fill, size: 12, color: toneOf(context))),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class InboxPage extends StatefulWidget {
  /// Set when another page wants a certain tab open here.
  static final want = ValueNotifier<int>(-1);

  /// When not empty: one app's letters only.
  final String only;
  final ScrollController? controller;
  const InboxPage({super.key, this.only = '', this.controller});
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  int _tab = 0;
  String _app = '';
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    _app = widget.only;
    if (widget.only.isNotEmpty) _tab = Hub.I.threadsOf(widget.only).any((t) => Hub.I.waits(t) && !t.forSheikh) ? 0 : 4;
    InboxPage.want.addListener(_wanted);
  }

  void _wanted() {
    final w = InboxPage.want.value;
    if (w < 0 || widget.only.isNotEmpty || !mounted) return;
    setState(() {
      _tab = w;
      _app = '';
      _q.clear();
    });
    InboxPage.want.value = -1;
  }

  @override
  void dispose() {
    InboxPage.want.removeListener(_wanted);
    _q.dispose();
    super.dispose();
  }

  bool _in(Thread t, int tab) => switch (tab) {
        0 => Hub.I.waits(t) && !t.forSheikh,
        1 => (t.answered || Hub.I.closed(t)) && !t.forSheikh,
        2 => Hub.I.follow.contains(t.id),
        3 => t.forSheikh,
        _ => true,
      };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, q = plain(_q.text.trim());
          final base = [
            for (final t in h.threads)
              if (_app.isEmpty || t.app == _app)
                if (q.isEmpty || plain('${t.name} ${t.last} ${t.no} ${h.notes[t.id] ?? ''}').contains(q)) t
          ];
          final list = [for (final t in base) if (_in(t, _tab)) t];
          // whoever has waited longest is answered first
          if (_tab == 0) list.sort((a, b) => h.pins.contains(a.id) != h.pins.contains(b.id) ? (h.pins.contains(a.id) ? -1 : 1) : a.at.compareTo(b.at));
          int n(int tab) => base.where((t) => _in(t, tab)).length;
          final tabs = [(0, 'تنتظر'), (1, 'رددتُ'), (2, 'للمتابعة'), if (h.threads.any((t) => t.forSheikh && (_app.isEmpty || t.app == _app))) (3, 'المشايخ'), (4, 'الكل')];
          final at = tabs.indexWhere((x) => x.$1 == _tab);
          final bad = [for (final a in h.shown) if (h.errors[a.id] != null && (_app.isEmpty || _app == a.id)) a];
          final counts = {for (final x in tabs) x.$1: n(x.$1)};
          return Page1(
            title: widget.only.isEmpty ? 'الرسائل' : 'رسائل ${h.app(widget.only).name}',
            root: widget.only.isEmpty,
            controller: widget.controller,
            onRefresh: h.refresh,
            actions: [
              if (h.reports.isNotEmpty) RoundButton(CupertinoIcons.flag_fill, 'البلاغات', onTap: () => go(context, ReportsPage(only: widget.only))),
              RoundButton(CupertinoIcons.arrow_clockwise, 'حدّث', busy: h.loading, onTap: h.refresh),
            ],
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                child: Field1(_q, 'ابحث بالاسم أو الكلام', onChanged: (_) => setState(() {}), lead: Padding(padding: const EdgeInsetsDirectional.only(start: 13), child: Icon(CupertinoIcons.search, size: 18, color: mutedOf(context)))),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Tabs1([for (final x in tabs) x.$1 != 4 && (counts[x.$1] ?? 0) > 0 ? '${x.$2} ${counts[x.$1]}' : x.$2], at < 0 ? 0 : at, (i) => setState(() => _tab = tabs[i].$1)),
              ),
              if (widget.only.isEmpty && h.linkedCount > 1)
                SizedBox(
                  height: 68,
                  child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(12, 14, 12, 10), children: [
                    for (final a in h.shown)
                      if (h.linked(a.id))
                        Tap(
                          label: a.name,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _app = _app == a.id ? '' : a.id);
                          },
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 180),
                            opacity: _app.isEmpty || _app == a.id ? 1 : .35,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(border: Border.all(color: _app == a.id ? toneOf(context) : Colors.transparent, width: 2), borderRadius: BorderRadius.circular(13)),
                              child: AppIcon(a, size: 36),
                            ),
                          ),
                        )
                  ]),
                )
              else
                const SizedBox(height: 14),
              for (final a in bad)
                Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 10), child: Text('${a.name}: ${h.errors[a.id]}', style: const TextStyle(fontSize: 13, height: 1.6, color: kAmber, fontWeight: FontWeight.w600))),
              if (h.linkedCount == 0 || (widget.only.isNotEmpty && !h.linked(widget.only)))
                Empty(CupertinoIcons.link, 'لم تربط ${widget.only.isEmpty ? 'تطبيقاتك' : 'هذا التطبيق'} بعد', sub: 'تدخل بحسابك في جوجل، فتظهر هنا الرسائل كلها.', action: Pill('افتح صفحة الربط', onTap: () => go(context, const LinkPage())))
              else if (list.isEmpty && h.loading)
                const Ghosts()
              else
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  layoutBuilder: (cur, old) => Stack(alignment: Alignment.topCenter, children: [...old, if (cur != null) cur]),
                  transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .015), end: Offset.zero).animate(a), child: c)),
                  child: KeyedSubtree(
                    key: ValueKey('$_tab/$_app'),
                    child: list.isEmpty
                        ? Empty(q.isEmpty && _tab == 0 ? CupertinoIcons.checkmark_circle : CupertinoIcons.tray,
                            q.isNotEmpty ? 'لا نتيجة' : const ['لا أحد ينتظر ردّك', 'لم تردّ على أحد بعد', 'لا شيء للمتابعة', 'لا أسئلة', 'لا رسائل'][_tab],
                            sub: _tab == 2 && q.isEmpty ? 'اضغط مطوّلًا على أي رسالة، ثم «أعود إليها لاحقًا».' : '')
                        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            if (_tab == 0 && list.length > 1) Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 8), child: Text('الأقدم انتظارًا أولًا', style: TextStyle(fontSize: 12.5, color: mutedOf(context)))),
                            Rows([for (final t in list) ThreadTile(t, key: ValueKey(t.id))]),
                          ]),
                  ),
                ),
            ],
          );
        },
      );
}

class ChatPage extends StatefulWidget {
  final Thread t;
  const ChatPage(this.t, {super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> with WidgetsBindingObserver {
  late Thread t = widget.t;
  late final _c = TextEditingController(text: Hub.I.drafts[t.id] ?? '');
  List<Bubble>? _l;
  String _err = '';
  bool _send = false, _justSent = false;
  Timer? _tick, _save;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) => _look());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _look();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    if (_save?.isActive ?? false) {
      _save!.cancel();
      final x = _c.text;
      Future.microtask(() => Hub.I.draft(t, x));
    }
    _c.dispose();
    super.dispose();
  }

  /// One small read each half minute: did he write while the page is open?
  Future<void> _look() async {
    if (_send || !mounted || WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused) return;
    try {
      final at = await Hub.I.bridges[t.app]!.peek(t);
      if (at != null && _l != null && at > t.at && mounted) {
        await Hub.I.refresh();
        t = Hub.I.freshOf(t) ?? t;
        await _load();
      }
    } catch (_) {}
  }

  Future<void> _load() async {
    try {
      final l = await Hub.I.bridges[t.app]!.open(t);
      if (mounted) setState(() => (_l = l, _err = ''));
    } catch (_) {
      if (mounted) setState(() => _err = 'تعذّر فتح المحادثة. تحقّق من الاتصال ثم أعد المحاولة.');
    }
  }

  Future<void> _go() async {
    final x = _c.text.trim();
    if (x.isEmpty || _send) return;
    if (t.forSheikh && !await sure(context, 'جواب باسم الشيخ', 'يصل هذا إلى السائل جوابًا من الشيخ، لا منك.', yes: 'أرسله')) return;
    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() => _send = true);
    _save?.cancel();
    final e = await Hub.I.reply(t, x);
    if (!mounted) return;
    setState(() => _send = false);
    if (e != null) return toast(context, e, bad: true);
    _c.clear();
    t = Hub.I.freshOf(t) ?? t;
    await _load();
    if (mounted) setState(() => _justSent = true);
  }

  Future<void> _ready() async {
    final x = await showModalBottomSheet<String>(context: context, backgroundColor: Colors.transparent, isScrollControlled: true, builder: (_) => const _ReadySheet());
    if (x == null || !mounted) return;
    setState(() => _c.text = _c.text.trim().isEmpty ? x : '${_c.text.trim()}\n$x');
    _c.selection = TextSelection.collapsed(offset: _c.text.length);
    Hub.I.draft(t, _c.text);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, a = h.app(t.app), b = h.bridges[t.app]!, hint = b.note(t), l = _l, st = stateOf(context, t), mine = h.notes[t.id];
          final next = [for (final x in h.waiting) if (x.id != t.id) x]..sort((x, y) => x.at.compareTo(y.at));
          final empty = _c.text.trim().isEmpty;
          return Scaffold(
            body: Stack(children: [
              Positioned.fill(
                child: Column(children: [
                  Expanded(
                    child: _err.isNotEmpty
                        ? Center(child: Empty(CupertinoIcons.wifi_slash, _err, action: Pill('أعد المحاولة', onTap: _load)))
                        : l == null
                            ? const Center(child: CupertinoActivityIndicator())
                            : ListView.builder(
                                reverse: true,
                                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                                padding: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + (mine == null ? 80 : 130), 14, 12),
                                itemCount: l.length,
                                itemBuilder: (c, i) {
                                  final k = l.length - 1 - i, m = l[k];
                                  DateTime d(int ms) => DateUtils.dateOnly(DateTime.fromMillisecondsSinceEpoch(ms));
                                  final head = m.at > 0 && (k == 0 || (l[k - 1].at > 0 && d(l[k - 1].at) != d(m.at)));
                                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                    if (head) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(fullDay(d(m.at)), textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: mutedOf(context)))),
                                    _Say(m, tail: k == l.length - 1 || l[k + 1].mine != m.mine),
                                    if (i == 0 && m.mine && t.read != null)
                                      Padding(
                                        padding: const EdgeInsetsDirectional.only(end: 6, top: 2),
                                        child: Text(t.read! ? 'قرأها' : 'وصلته، ولم يقرأها بعد', textAlign: TextAlign.end, style: TextStyle(fontSize: 11.5, color: t.read! ? toneOf(context) : mutedOf(context), fontWeight: FontWeight.w600)),
                                      ),
                                  ]);
                                }),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    child: _justSent
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                            child: next.isEmpty
                                ? Text('لم يبقَ أحد ينتظر ردّك', textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: toneOf(context), fontWeight: FontWeight.w600))
                                : Tap(
                                    onTap: () => Navigator.of(context).pushReplacement(CupertinoPageRoute(builder: (_) => ChatPage(next.first))),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                      decoration: BoxDecoration(color: softOf(context), borderRadius: BorderRadius.circular(18)),
                                      child: Row(children: [
                                        AppIcon(h.app(next.first.app), size: 28),
                                        const SizedBox(width: 10),
                                        Expanded(child: Text('التالي: ${next.first.name.isEmpty ? 'بلا اسم' : next.first.name}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                                        Text('بقي ${next.length}', style: TextStyle(fontSize: 13, color: mutedOf(context))),
                                        const SizedBox(width: 6),
                                        Icon(CupertinoIcons.chevron_forward, size: 15, color: mutedOf(context)),
                                      ]),
                                    ),
                                  ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (hint.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 10), child: Text(hint, style: TextStyle(fontSize: 13, height: 1.65, color: mutedOf(context)))),
                        if (b.acts(t).isNotEmpty) ActRow(t.app, b.acts(t), done: () => Navigator.pop(context)),
                        if (b.canReply(t))
                          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            if (!t.forSheikh) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: GlassCircle(CupertinoIcons.text_badge_plus, size: 46, tip: 'ردود جاهزة', color: toneOf(context), onTap: _ready)),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(color: cardOf(context), borderRadius: BorderRadius.circular(24), border: Border.all(color: lineOf(context))),
                                child: TextField(
                                  controller: _c,
                                  minLines: 1,
                                  maxLines: 6,
                                  cursorColor: toneOf(context),
                                  style: TextStyle(fontSize: 15.5, height: 1.55, color: inkOf(context)),
                                  onChanged: (x) {
                                    setState(() {});
                                    _save?.cancel();
                                    _save = Timer(const Duration(milliseconds: 700), () => h.draft(t, x));
                                  },
                                  decoration: InputDecoration(
                                      hintText: t.forSheikh ? 'اكتب جواب الشيخ' : 'اكتب ردّك', hintStyle: TextStyle(color: mutedOf(context)), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Tap(
                              label: 'أرسل',
                              low: .88,
                              onTap: empty ? null : _go,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(color: empty ? softOf(context) : toneOf(context), shape: BoxShape.circle),
                                child: _send ? CupertinoActivityIndicator(color: dark(context) ? Colors.black : Colors.white) : Icon(CupertinoIcons.arrow_up, size: 21, color: empty ? mutedOf(context) : (dark(context) ? Colors.black : Colors.white)),
                              ),
                            ),
                          ]),
                      ]),
                    ),
                  ),
                ]),
              ),
              Positioned(
                top: MediaQuery.paddingOf(context).top + 6,
                left: 12,
                right: 12,
                child: Column(children: [
                  Glass(
                    radius: 32,
                    child: SizedBox(
                      height: 62,
                      child: Row(children: [
                        const SizedBox(width: 11),
                        Tap(low: .88, label: 'رجوع', onTap: () => Navigator.pop(context), child: const CrystalBack()),
                        const SizedBox(width: 11),
                        AppIcon(a, size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t.name.isEmpty ? 'بلا اسم' : t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.35)),
                            Text(st.$1.isEmpty ? a.name : st.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.3, color: st.$2, fontWeight: FontWeight.w600, height: 1.4)),
                          ]),
                        ),
                        Builder(
                          builder: (c) => Tap(
                            low: .88,
                            label: 'خيارات',
                            onTap: () {
                              final r = c.findRenderObject() as RenderBox;
                              threadMenu(context, t, r.localToGlobal(r.size.center(Offset.zero)));
                            },
                            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12), child: Icon(CupertinoIcons.ellipsis, size: 22, color: inkOf(context))),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  if (mine != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Glass(
                        radius: 18,
                        lifted: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          child: Row(children: [
                            Icon(CupertinoIcons.pencil, size: 15, color: toneOf(context)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(mine, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: mutedOf(context), height: 1.4))),
                          ]),
                        ),
                      ),
                    ),
                ]),
              ),
            ]),
          );
        },
      );
}

/// Answers he writes often: a touch puts one in the writing box, where he may still change it.
class _ReadySheet extends StatefulWidget {
  const _ReadySheet();
  @override
  State<_ReadySheet> createState() => _ReadySheetState();
}

class _ReadySheetState extends State<_ReadySheet> {
  bool _edit = false;
  Future<void> _write([int at = -1]) async {
    final l = [...Hub.I.ready];
    final x = await askText(context, at < 0 ? 'ردّ جاهز جديد' : 'عدّل الردّ', hint: 'اكتب نصّ الردّ', initial: at < 0 ? '' : l[at]);
    if (x == null || x.trim().isEmpty) return;
    at < 0 ? l.add(x.trim()) : l[at] = x.trim();
    Hub.I.setReady(l);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = Hub.I.ready;
    return Container(
      margin: const EdgeInsets.all(10),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .7),
      decoration: BoxDecoration(color: bgOf(context), borderRadius: BorderRadius.circular(32)),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 16, 12),
            child: Row(children: [
              const Expanded(child: Text('ردود جاهزة', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
              RoundButton(CupertinoIcons.plus, 'أضف', onTap: _write),
              RoundButton(_edit ? CupertinoIcons.checkmark : CupertinoIcons.pencil, 'تحرير', onTap: () => setState(() => _edit = !_edit)),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 16),
              child: l.isEmpty
                  ? const Empty(CupertinoIcons.text_bubble, 'لا ردود جاهزة')
                  : Rows([
                      for (var i = 0; i < l.length; i++)
                        Tap(
                          onTap: () => _edit ? _write(i) : Navigator.pop(context, l[i]),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                            child: Row(children: [
                              Expanded(child: Text(l[i], style: const TextStyle(fontSize: 14.5, height: 1.65))),
                              if (_edit)
                                Tap(
                                    label: 'احذف',
                                    onTap: () {
                                      Hub.I.setReady([...l]..removeAt(i));
                                      setState(() {});
                                    },
                                    child: const Padding(padding: EdgeInsetsDirectional.only(start: 12), child: Icon(CupertinoIcons.minus_circle_fill, color: kRed, size: 22))),
                            ]),
                          ),
                        )
                    ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Say extends StatelessWidget {
  final Bubble m;

  /// The last of a run by the same writer: it carries the little corner.
  final bool tail;
  const _Say(this.m, {this.tail = true});
  @override
  Widget build(BuildContext context) {
    final fg = m.mine ? (dark(context) ? const Color(0xFFEAF7F2) : Colors.white) : inkOf(context);
    return Align(
      alignment: m.mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Builder(
        builder: (c) => GestureDetector(
          onLongPress: () async {
            final b = c.findRenderObject() as RenderBox;
            final v = await showGlassMenu<int>(context, b.localToGlobal(b.size.center(Offset.zero)), [
              const MenuItem(0, 'انسخ', CupertinoIcons.doc_on_doc),
              if (m.mine) const MenuItem(1, 'احفظه ردًّا جاهزًا', CupertinoIcons.text_badge_plus),
            ]);
            if (v == null || !context.mounted) return;
            if (v == 0) Clipboard.setData(ClipboardData(text: m.text));
            if (v == 1 && !Hub.I.ready.contains(m.text)) Hub.I.setReady([...Hub.I.ready, m.text]);
            toast(context, v == 0 ? 'نُسخت الرسالة' : 'أُضيف إلى الردود الجاهزة');
          },
          child: Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .8),
            margin: EdgeInsets.only(top: 2, bottom: tail ? 8 : 2),
            padding: const EdgeInsets.fromLTRB(15, 9, 15, 7),
            decoration: BoxDecoration(
              color: m.mine ? (dark(context) ? const Color(0xFF14513F) : const Color(0xFF0B6B50)) : cardOf(context),
              borderRadius: BorderRadiusDirectional.only(
                  topStart: const Radius.circular(20), topEnd: const Radius.circular(20), bottomStart: Radius.circular(m.mine || !tail ? 20 : 6), bottomEnd: Radius.circular(m.mine && tail ? 6 : 20)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (m.who.isNotEmpty) Text(m.who, style: TextStyle(fontSize: 12, height: 1.5, fontWeight: FontWeight.w700, color: fg.withValues(alpha: .75))),
              Text(m.text, style: TextStyle(fontSize: 15.5, height: 1.7, color: fg)),
              if (m.at > 0) Text(clock(m.at), style: TextStyle(fontSize: 11, height: 1.6, color: fg.withValues(alpha: .6))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The buttons under a report or a request.
class ActRow extends StatefulWidget {
  final String app;
  final List<Act> acts;
  final VoidCallback? done;
  final List<Widget> more;
  const ActRow(this.app, this.acts, {super.key, this.done, this.more = const []});
  @override
  State<ActRow> createState() => _ActRowState();
}

class _ActRowState extends State<ActRow> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (final w in widget.more) ...[Expanded(child: w), const SizedBox(width: 8)],
        for (var i = 0; i < widget.acts.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Pill(widget.acts[i].label, soft: true, danger: widget.acts[i].danger, onTap: _busy
                ? null
                : () async {
                    final a = widget.acts[i];
                    if (a.ask.isNotEmpty && !await sure(context, a.label, a.ask, yes: a.label, danger: a.danger)) return;
                    if (!mounted) return;
                    setState(() => _busy = true);
                    final e = await Hub.I.act(widget.app, a);
                    if (!context.mounted) return;
                    setState(() => _busy = false);
                    toast(context, e ?? 'تمّ', bad: e != null);
                    if (e == null) widget.done?.call();
                  }),
          ),
        ]
      ]);
}

class ReportsPage extends StatelessWidget {
  final String only;
  const ReportsPage({super.key, this.only = ''});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, l = only.isEmpty ? h.reports : h.reportsOf(only);
          return Page1(title: 'البلاغات', onRefresh: h.refresh, children: [
            if (l.isEmpty)
              h.linkedCount == 0
                  ? Empty(CupertinoIcons.link, 'لم تربط تطبيقاتك بعد', action: Pill('افتح صفحة الربط', onTap: () => go(context, const LinkPage())))
                  : const Empty(CupertinoIcons.checkmark_circle, 'لا بلاغات'),
            for (final r in l)
              Padding(
                key: ValueKey('${r.app}/${r.id}'),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      AppIcon(h.app(r.app), size: 34),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.4)),
                          Text('${h.app(r.app).name}  ·  ${ago(r.at)}', style: TextStyle(fontSize: 12.5, color: mutedOf(context), height: 1.4)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    if (r.text.isNotEmpty) SelectableText(r.text, style: const TextStyle(fontSize: 15, height: 1.75)),
                    if (r.by.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(r.by, style: TextStyle(fontSize: 13, height: 1.6, color: mutedOf(context)))),
                    const SizedBox(height: 14),
                    ActRow(r.app, r.acts, more: [
                      if (r.email.isNotEmpty)
                        Pill('ردّ بالبريد', soft: true, onTap: () => launchUrl(Uri(scheme: 'mailto', path: r.email, query: 'subject=${Uri.encodeComponent('بخصوص رسالتك في تطبيق ${h.app(r.app).name}')}')))
                    ]),
                  ]),
                ),
              ),
          ]);
        },
      );
}
