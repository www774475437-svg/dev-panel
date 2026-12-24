import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/hub.dart';
import '../data/models.dart';
import 'kit.dart';
import 'link_page.dart';

class ThreadTile extends StatelessWidget {
  final Thread t;
  const ThreadTile(this.t, {super.key});
  @override
  Widget build(BuildContext context) {
    final a = Hub.I.app(t.app);
    return Tap(
      onTap: () => go(context, ChatPage(t)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AppIcon(a, size: 44),
          const SizedBox(width: 13),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(t.name.isEmpty ? 'بلا اسم' : t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, height: 1.4, fontWeight: t.waiting ? FontWeight.w700 : FontWeight.w600))),
                const SizedBox(width: 8),
                Text(ago(t.at), style: TextStyle(fontSize: 12, color: t.waiting ? toneOf(context) : mutedOf(context), fontWeight: t.waiting ? FontWeight.w600 : FontWeight.w400)),
              ]),
              Text(t.last, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.55, color: t.waiting ? inkOf(context) : mutedOf(context))),
              Row(children: [
                Flexible(child: Text([a.name, if (t.tag.isNotEmpty) t.tag].join('  ·  '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, height: 1.6, color: mutedOf(context)))),
                if (t.waiting) ...[const SizedBox(width: 7), Container(width: 7, height: 7, decoration: BoxDecoration(color: t.forSheikh ? kAmber : kRed, shape: BoxShape.circle))],
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class InboxPage extends StatefulWidget {
  /// Set when another page alone wants a certain tab open here.
  static final want = ValueNotifier<int>(-1);

  /// When not empty: one app's letters only.
  final String only;
  const InboxPage({super.key, this.only = ''});
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  int _tab = 0;
  late String _app = widget.only;
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.only.isNotEmpty) _tab = 1;
    InboxPage.want.addListener(_wanted);
  }

  void _wanted() {
    if (InboxPage.want.value < 0 || widget.only.isNotEmpty || !mounted) return;
    setState(() {
      _tab = InboxPage.want.value;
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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, q = _q.text.trim();
          final base = [
            for (final t in h.threads)
              if (_app.isEmpty || t.app == _app)
                if (q.isEmpty || '${t.name} ${t.last} ${t.no}'.contains(q)) t
          ];
          final list = [
            for (final t in base)
              if (_tab == 1 || (_tab == 0 && t.waiting && !t.forSheikh) || (_tab == 2 && t.forSheikh)) t
          ];
          final sheikhs = widget.only.isEmpty || h.threads.any((t) => t.app == widget.only && t.forSheikh);
          final bad = [for (final a in h.shown) if (h.errors[a.id] != null && (_app.isEmpty || _app == a.id)) a];
          return Page1(
            title: widget.only.isEmpty ? 'الرسائل' : 'رسائل ${h.app(widget.only).name}',
            root: widget.only.isEmpty,
            onRefresh: h.refresh,
            actions: [RoundButton(CupertinoIcons.flag, 'البلاغات', onTap: () => go(context, ReportsPage(only: widget.only)))],
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: Field1(_q, 'ابحث بالاسم أو الكلام', onChanged: (_) => setState(() {}), lead: Padding(padding: const EdgeInsetsDirectional.only(start: 13), child: Icon(CupertinoIcons.search, size: 18, color: mutedOf(context)))),
              ),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Tabs1(['تنتظر ردّي', 'الكل', if (sheikhs) 'أسئلة المشايخ'], _tab.clamp(0, sheikhs ? 2 : 1), (i) => setState(() => _tab = i))),
              if (widget.only.isEmpty && h.linkedCount > 1)
                SizedBox(
                  height: 66,
                  child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(12, 14, 12, 8), children: [
                    for (final a in h.shown)
                      if (h.linked(a.id))
                        Tap(
                          label: a.name,
                          onTap: () => setState(() => _app = _app == a.id ? '' : a.id),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 160),
                            opacity: _app.isEmpty || _app == a.id ? 1 : .35,
                            child: Container(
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                  child: Text('${a.name}: ${h.errors[a.id]}', style: const TextStyle(fontSize: 13, height: 1.6, color: kAmber, fontWeight: FontWeight.w600)),
                ),
              if (h.linkedCount == 0 || (widget.only.isNotEmpty && !h.linked(widget.only)))
                Empty(CupertinoIcons.link, 'لم تربط ${widget.only.isEmpty ? 'تطبيقاتك' : 'هذا التطبيق'} بعد',
                    sub: 'تدخل بحسابك في جوجل، فتظهر هنا الرسائل كلها.', action: Pill('افتح صفحة الربط', onTap: () => go(context, const LinkPage())))
              else if (list.isEmpty && h.loading)
                const Padding(padding: EdgeInsets.all(60), child: CupertinoActivityIndicator())
              else if (list.isEmpty)
                Empty(q.isEmpty ? CupertinoIcons.checkmark_circle : CupertinoIcons.search, q.isNotEmpty ? 'لا نتيجة' : (_tab == 0 ? 'لا أحد ينتظر ردّك' : 'لا رسائل'))
              else
                Rows([for (final t in list) ThreadTile(t)]),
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

class _ChatPageState extends State<ChatPage> {
  late Thread t = widget.t;
  final _c = TextEditingController();
  List<Bubble>? _l;
  String _err = '';
  bool _send = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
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
    setState(() => _send = true);
    final e = await Hub.I.reply(t, x);
    if (!mounted) return;
    setState(() => _send = false);
    if (e != null) return toast(context, e, bad: true);
    HapticFeedback.lightImpact();
    _c.clear();
    t.waiting = false;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final a = Hub.I.app(t.app), b = Hub.I.bridges[t.app]!, note = b.note(t), l = _l;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(62),
        child: Glass(
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 62,
              child: Row(children: [
                CupertinoButton(padding: const EdgeInsets.symmetric(horizontal: 14), onPressed: () => Navigator.pop(context), child: Icon(CupertinoIcons.back, color: toneOf(context))),
                AppIcon(a, size: 38),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.name.isEmpty ? 'بلا اسم' : t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.35)),
                    Text([a.name, if (t.tag.isNotEmpty) t.tag, if (t.no.isNotEmpty) 'رقمه ${t.no}'].join('  ·  '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: mutedOf(context), height: 1.4)),
                  ]),
                ),
                const SizedBox(width: 14),
              ]),
            ),
          ),
        ),
      ),
      body: Column(children: [
        Expanded(
          child: _err.isNotEmpty
              ? Empty(CupertinoIcons.wifi_slash, _err, action: Pill('أعد المحاولة', onTap: _load))
              : l == null
                  ? const Center(child: CupertinoActivityIndicator())
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      itemCount: l.length,
                      itemBuilder: (c, i) {
                        final k = l.length - 1 - i, m = l[k];
                        DateTime d(int ms) => DateUtils.dateOnly(DateTime.fromMillisecondsSinceEpoch(ms));
                        final head = m.at > 0 && (k == 0 || (l[k - 1].at > 0 && d(l[k - 1].at) != d(m.at)));
                        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          if (head) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(fullDay(d(m.at)), textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: mutedOf(context)))),
                          _Say(m),
                        ]);
                      }),
        ),
        Glass(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (note.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 10), child: Text(note, style: TextStyle(fontSize: 13, height: 1.65, color: mutedOf(context)))),
                if (b.acts(t).isNotEmpty) ActRow(t.app, b.acts(t), done: () => Navigator.pop(context)),
                if (b.canReply(t))
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(child: Field1(_c, 'اكتب ردّك', lines: 6, onChanged: (_) => setState(() {}))),
                    const SizedBox(width: 10),
                    Tap(
                      label: 'أرسل',
                      onTap: _c.text.trim().isEmpty ? null : _go,
                      child: Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(color: _c.text.trim().isEmpty ? softOf(context) : toneOf(context), shape: BoxShape.circle),
                        child: _send
                            ? const CupertinoActivityIndicator(color: Colors.white)
                            : Icon(CupertinoIcons.arrow_up, size: 21, color: _c.text.trim().isEmpty ? mutedOf(context) : (dark(context) ? Colors.black : Colors.white)),
                      ),
                    ),
                  ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Say extends StatelessWidget {
  final Bubble m;
  const _Say(this.m);
  @override
  Widget build(BuildContext context) {
    final fg = m.mine ? (dark(context) ? const Color(0xFFEAF7F2) : Colors.white) : inkOf(context);
    return Align(
      alignment: m.mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: GestureDetector(
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: m.text));
          HapticFeedback.mediumImpact();
          toast(context, 'نُسخت الرسالة');
        },
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(15, 10, 15, 8),
          decoration: BoxDecoration(
            color: m.mine ? (dark(context) ? const Color(0xFF14513F) : const Color(0xFF0B6B50)) : cardOf(context),
            borderRadius: BorderRadiusDirectional.only(
                topStart: const Radius.circular(20), topEnd: const Radius.circular(20), bottomStart: Radius.circular(m.mine ? 20 : 6), bottomEnd: Radius.circular(m.mine ? 6 : 20)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (m.who.isNotEmpty) Text(m.who, style: TextStyle(fontSize: 12, height: 1.5, fontWeight: FontWeight.w700, color: fg.withValues(alpha: .75))),
            Text(m.text, style: TextStyle(fontSize: 15.5, height: 1.7, color: fg)),
            if (m.at > 0) Text(clock(m.at), style: TextStyle(fontSize: 11, height: 1.6, color: fg.withValues(alpha: .6))),
          ]),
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
