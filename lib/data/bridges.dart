import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/fire.dart';
import 'apps.dart';
import 'features.dart';
import 'models.dart';

int _n(Object? v) => v is num ? v.toInt() : 0;
String _s(Object? v) => v == null ? '' : '$v'.trim();
String _cut(String t, int n) => t.length > n ? t.substring(0, n) : t;
int get _now => DateTime.now().millisecondsSinceEpoch;
DateTime get _day0 {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

/// How many days back the charts go.
const kDays = 30;
DateTime _back(int days) => DateTime(_day0.year, _day0.month, _day0.day - days);

/// How one app keeps its letters, reports and numbers. Each app has its own, written in that app's own words,
/// so what he answers here is read there exactly as if he had answered inside it.
abstract class Bridge {
  final AppDef app;
  final Fire f;
  Bridge(this.app, this.f);

  /// How he proves himself to this app: 'google', 'mail' (e-mail and password), or 'code' (the developer's code).
  String get linkKind => 'google';

  /// What the app's own server gave this panel to be known by (kept in the phone's keychain).
  String secret = '';

  /// False where the app has no Firestore of its own to knock on.
  bool get usesFire => true;

  /// After Google or the password said who he is: whatever else the app asks. Null when all is well.
  Future<String?> afterSignIn() async => null;
  Future<void> beforeSignOut() async {}

  /// What this app has of its own, beyond letters and numbers.
  List<Feature> get features => featuresOf(this);

  Future<List<Thread>> threads() async => const [];
  Future<List<Bubble>> open(Thread t) async => const [];
  Future<void> reply(Thread t, String text) => throw const FireError('UNSUPPORTED', '');

  /// When the conversation last changed, for one read; null where the app cannot say so cheaply.
  Future<int?> peek(Thread t) async => null;

  /// A word shown above the writing box, or '' when there is nothing to say.
  String note(Thread t) => '';
  bool canReply(Thread t) => true;
  List<Act> acts(Thread t) => const [];

  Future<List<Report>> reports() async => const [];
  Future<AppStats> stats();

  /// What the app counts in the open, read before he links it; null when there is nothing.
  Future<AppStats?> openStats() async => null;

  bool get hasNotice => false;
  Future<String> notice() async => '';
  Future<void> setNotice(String text) => throw const FireError('UNSUPPORTED', '');

  bool get hasHelpers => false;
  Future<List<Helper>> helpers() async => const [];
  Future<void> dropHelper(Helper h) => throw const FireError('UNSUPPORTED', '');

  /// Counts that fail alone (one refused number does not hide the others); if all fail, it says so.
  Future<List<int?>> counts(List<(String, List<Cond>)> qs) async {
    FireError? bad;
    final r = await Future.wait([
      for (final q in qs)
        f.count(q.$1, where: q.$2).then<int?>((v) => v, onError: (Object e) {
          if (e is FireError) bad = e;
          return null;
        })
    ]);
    if (bad != null && r.every((x) => x == null)) throw bad!;
    return r;
  }

  static Bridge? of(AppDef a, Fire f) => switch (a.id) {
        'tibyan' => TibyanBridge(a, f),
        'alhashidi' => HashidiBridge(a, f),
        'masjid' => MasjidBridge(a, f),
        'chroma' => ChromaBridge(a, f),
        'muntaqayat' => MuntaqayatBridge(a, f),
        'ibnshabira' || 'salman' => SheikhBridge(a, f),
        'sada' || 'alaudi' => SadaBridge(a, f),
        'library' => LibraryBridge(a, f),
        'ledger' => LedgerBridge(a, f),
        _ => null,
      };
}

// ================================================================ تبيان القرآن

class TibyanBridge extends Bridge {
  TibyanBridge(super.app, super.f);

  @override
  Future<List<Thread>> threads() async => [
        for (final d in await f.query('dm', orderBy: 'at', desc: true, limit: 80))
          Thread(app.id, _s(d['id']), name: _s(d['name']), last: _s(d['last']), at: _n(d['at']), waiting: d['wait'] == true, answered: d['wait'] != true, answeredAt: d['wait'] != true ? _n(d['at']) : 0)
      ];
  @override
  Future<int?> peek(Thread t) async => _n((await f.get('dm/${t.key}'))?['at']);

  @override
  Future<List<Bubble>> open(Thread t) async => [
        for (final m in (await f.query('dm/${t.key}/msgs', orderBy: 'at', desc: true, limit: 150)).reversed)
          Bubble(_s(m['text']), _n(m['at']), mine: m['dev'] == true)
      ];

  @override
  Future<void> reply(Thread t, String text) => f.commit([
        Put('dm/${t.key}/msgs/${Fire.newId()}', {'dev': true, 'text': _cut(text, 1500), 'at': _now}, merge: false),
        Put('dm/${t.key}', {if (t.name.isNotEmpty) 'name': t.name, 'last': _cut(text, 80), 'at': _now, 'wait': false}),
      ]);

  @override
  Future<List<Report>> reports() async => [
        for (final d in await f.query('reports', orderBy: 'at', desc: true, limit: 100))
          if (d['type'] == 'chreq')
            Report(app.id, _s(d['id']),
                title: 'طلب زيادة التحدّيات',
                text: 'يطلب أن يُزاد له في التحدّيات اليومية. رقمه ${_s(d['no'])}',
                by: _s(d['fromName']),
                at: _n(d['at']),
                acts: [Act('أغلق الطلب', () => f.commit([Put.delete('reports/${d['id']}')]))])
          else
            Report(app.id, _s(d['id']),
                title: '${d['msg']}'.startsWith('durra:') ? 'بلاغ على درّة' : 'بلاغ على رسالة في المنتدى',
                text: _s(d['text']),
                by: 'كتبها ${_s(d['by'])}، وأبلغ ${_s(d['fromName'])}',
                at: _n(d['at']),
                acts: [
                  if (!'${d['msg']}'.startsWith('durra:') && _s(d['msg']).isNotEmpty)
                    Act('احذف الرسالة', () => f.commit([Put.delete('forum/${d['msg']}'), Put.delete('reports/${d['id']}')]),
                        danger: true, ask: 'تُحذف الرسالة من منتدى تبيان القرآن نهائيًا.'),
                  Act('أغلق البلاغ', () => f.commit([Put.delete('reports/${d['id']}')])),
                ])
      ];

  /// The app's own day number: it turns at two in the morning, universal time.
  int _arena() => (DateTime.now().toUtc().millisecondsSinceEpoch - 2 * 3600000) ~/ 86400000;

  @override
  Future<AppStats> stats() async {
    final d0 = _day0.millisecondsSinceEpoch, w = _back(6).millisecondsSinceEpoch, m = _back(29).millisecondsSinceEpoch;
    final a = _arena();
    final r = await counts([
      ('users', []),
      ('users', [('at', '>=', d0)]),
      ('users', [('at', '>=', w)]),
      ('users', [('at', '>=', m)]),
      ('durar', []),
      ('durar', [('at', '>=', d0)]),
      ('forum', []),
      ('forum', [('at', '>=', d0)]),
      ('dm', [('wait', '==', true)]),
      ('reports', []),
      ('msheikhs', []),
      ('mods', []),
      // every copy of the app has one paper in «use», with or without an account
      ('use', [('l', '>', 0)]),
      ('use', [('f', '>=', a - 6), ('f', '<=', a)]), // a link's paper keeps a time there, not a day
      ('use', [('l', '>=', a - 6)]),
      ('umrah', []),
      ('errs', []),
      for (var i = 13; i >= 0; i--) ('use', [('h.d${a - i}.r', '>=', 0)]),
    ]);
    final days = r.sublist(17), any = days.any((x) => x != null);
    final mins = await Future.wait([for (final k in ['r', 'l', 't']) f.sum('use', 'h.d$a.$k', where: [('h.d$a.$k', '>=', 0)])]);
    return AppStats(
      at: _now,
      users: r[12],
      newWeek: r[13],
      activeDay: days.last,
      activeWeek: r[14],
      daysTitle: 'من فتحوا التطبيق كل يوم',
      days: any ? [for (var i = 0; i < 14; i++) DayPoint(_back(13 - i), days[i] ?? 0)] : const [],
      groups: [
        StatGroup('القرّاء', [Stat('كل من استعمله', r[12]), Stat('فتحوه اليوم', days.last), Stat('أمس', days[12]), Stat('نشطون في 7 أيام', r[14]), Stat('بدأوا في 7 أيام', r[13])],
            note: 'كل نسخة من التطبيق تُحسب مرة، بحساب أو بلا حساب. بدأ العدّ من نسخة 25 ديسمبر، فمن لم يحدّث لا يظهر.'),
        StatGroup('اليوم', [Stat('دقائق القراءة', mins[0]), Stat('دقائق الاستماع', mins[1]), Stat('مرات التسميع', mins[2])]),
        StatGroup('الحسابات', [Stat('كل المسجّلين', r[0]), Stat('جدد اليوم', r[1]), Stat('جدد 7 أيام', r[2]), Stat('جدد 30 يومًا', r[3])]),
        StatGroup('المشاركة', [Stat('الدرر', r[4]), Stat('درر اليوم', r[5]), Stat('رسائل المنتدى', r[6]), Stat('المنتدى اليوم', r[7]), Stat('في مسابقة العمرة', r[15])]),
        StatGroup('الإدارة', [Stat('رسائل تنتظر', r[8]), Stat('البلاغات', r[9]), Stat('شيوخ المقرأة', r[10]), Stat('المشرفون', r[11]), Stat('أنواع الأعطال', r[16])]),
      ],
    );
  }

  @override
  bool get hasNotice => true;
  @override
  Future<String> notice() async => _s((await f.get('config/main'))?['notice']);
  @override
  Future<void> setNotice(String text) async {
    final now = _now;
    final l = [...((await f.get('config/main'))?['ann'] as List? ?? const [])];
    if (text.isNotEmpty) l.add({'t': text, 'id': 'n$now', 'at': now});
    await f.commit([
      Put('config/main', {'notice': text, 'noticeId': text.isEmpty ? '' : 'n$now', 'ann': l.length > 40 ? l.sublist(l.length - 40) : l})
    ]);
  }

  @override
  bool get hasHelpers => true;
  @override
  Future<List<Helper>> helpers() async => [for (final d in await f.query('mods', limit: 100)) Helper(_s(d['id']), _s(d['name']), '${(d['perms'] as List? ?? const []).length} صلاحيات')];
  @override
  Future<void> dropHelper(Helper h) => f.commit([Put.delete('mods/${h.id}')]);
}

// ================================================================ القرآن كروما

class ChromaBridge extends Bridge {
  ChromaBridge(super.app, super.f);

  @override
  Future<List<Thread>> threads() async => [
        for (final d in await f.query('msgs', orderBy: 'at', desc: true, limit: 80))
          Thread(app.id, _s(d['id']),
              name: _s(d['name']), last: _s(d['last']), at: _n(d['at']), waiting: d['wait'] == true, answered: d['wait'] != true && _n(d['ansAt']) > 0, answeredAt: _n(d['ansAt']), by: _s(d['ans']) == 'المطوّر' ? '' : _s(d['ans']), no: _s(d['num']), tag: d['kind'] == 'contrib' ? 'طلب مساهمة' : '')
      ];
  @override
  Future<int?> peek(Thread t) async => _n((await f.get('msgs/${t.key}'))?['at']);

  @override
  Future<List<Bubble>> open(Thread t) async => [
        for (final m in (await f.query('msgs/${t.key}/m', orderBy: 'at', desc: true, limit: 300)).reversed)
          Bubble(_s(m['t']), _n(m['at']), mine: m['role'] != 'user', who: m['role'] == 'mod' ? 'المشرف ${_s(m['name'])}' : '')
      ];

  @override
  Future<void> reply(Thread t, String text) => f.commit([
        Put('msgs/${t.key}/m/${Fire.newId()}', {'by': f.uid, 'role': 'dev', 'name': 'المطوّر', 't': _cut(text, 2000), 'at': _now}, merge: false),
        Put('msgs/${t.key}', {'last': _cut(text, 140), 'at': _now, 'wait': false, 'n': const Inc(1), 'ans': 'المطوّر', 'ansAt': _now}),
      ]);

  @override
  Future<List<Report>> reports() async => [
        for (final d in await f.query('reports', orderBy: 'at', desc: true, limit: 200))
          if (_s(d['state']).isEmpty || d['state'] == 'new')
            Report(app.id, _s(d['id']),
                title: _n(d['num']) > 0 ? 'بلاغ على المقطع ${_n(d['num'])}' : 'بلاغ على مقطع',
                text: _s(d['why']),
                at: _n(d['at']),
                acts: [
                  if (_s(d['v']).isNotEmpty)
                    Act('أخفِ المقطع', () => f.commit([Put('videos/${d['v']}', {'hidden': true}, mustExist: true), Put('reports/${d['id']}', {'state': 'done', 'res': 'hidden', 'by2': f.uid})]),
                        danger: true, ask: 'يُخفى المقطع عن الجميع، وتستطيع إظهاره من التطبيق نفسه.'),
                  Act('أغلق البلاغ', () => f.commit([Put('reports/${d['id']}', {'state': 'done', 'by2': f.uid})])),
                ])
      ];

  @override
  Future<AppStats?> openStats() => open_();

  static final Map<String, int> _past = {};
  static Future<int?> _dayCount(int back) async {
    final k = _dk(_back(back));
    if (back > 1 && _past.isEmpty) {
      try {
        for (final e in (jsonDecode((await SharedPreferences.getInstance()).getString('chroma_days') ?? '{}') as Map).entries) {
          _past['${e.key}'] = e.value as int;
        }
      } catch (_) {}
    }
    if (back > 1 && _past[k] != null) return _past[k];
    final v = await _abacus(k);
    if (back > 1 && v != null) _past[k] = v;
    return v;
  }

  static Future<int?> _abacus(String k) async {
    try {
      final r = await http.get(Uri.parse('https://abacus.jasoncameron.dev/get/quran-chroma-athari/$k')).timeout(const Duration(seconds: 12));
      if (r.statusCode == 404) return 0;
      return r.statusCode == 200 ? _n((jsonDecode(r.body) as Map)['value']) : null;
    } catch (_) {
      return null;
    }
  }

  static String _dk(DateTime d) => 'd${d.year}${'${d.month}'.padLeft(2, '0')}${'${d.day}'.padLeft(2, '0')}';

  /// The counters every copy of the app reports to, open to read without signing in.
  static Future<AppStats> open_() async {
    final days = await Future.wait([for (var i = kDays - 1; i >= 0; i--) _dayCount(i)]);
    try {
      await (await SharedPreferences.getInstance()).setString('chroma_days', jsonEncode(_past));
    } catch (_) {}
    final k = await Future.wait([for (final x in const ['users', 'opens', 'videos', 'publish', 'saves', 'shares', 'minutes', 'users-ios', 'users-app', 'users-web', 'users-mac']) _abacus(x)]);
    final wk = days.sublist(kDays - 7);
    return AppStats(
      at: _now,
      activeDay: days.last,
      daysTitle: 'من فتحوا التطبيق كل يوم',
      days: [for (var i = 0; i < kDays; i++) DayPoint(_back(kDays - 1 - i), days[i] ?? 0)],
      groups: [
        StatGroup('الزيارات', [Stat('فتحوه اليوم', days.last), Stat('أمس', days[kDays - 2]), Stat('زيارات 7 أيام', wk.every((x) => x == null) ? null : wk.fold<int>(0, (a, b) => a + (b ?? 0))), Stat('مرات الفتح كلها', k[1])],
            note: 'كل جهاز يُحسب مرة في اليوم. فمن فتحه 7 أيام يُحسب 7 زيارات، ومنها أجهزتك وتجاربك.'),
        StatGroup('صناعة المقاطع', [Stat('مقاطع كروما', k[2]), Stat('مقاطع بخلفية', k[3]), Stat('مرات الحفظ', k[4]), Stat('ضغط زر المشاركة', k[5])],
            note: 'هذه مقاطع صُنعت على الأجهزة، وليست منشورة في التطبيق. والمقطع الواحد قد يُحفظ أكثر من مرة.'),
        StatGroup('الأجهزة منذ البداية', [Stat('الموقع', k[9]), Stat('آيفون', k[7]), Stat('أندرويد', k[8]), Stat('ماك', k[10])],
            note: 'ليست عدد أشخاص: من حذف التطبيق ثم أعاده، أو فتح الموقع من متصفح آخر، يُحسب من جديد.'),
      ],
    );
  }

  @override
  Future<AppStats> stats() async {
    const d = 86400000;
    final o = await open_(), t = _now;
    final r = await counts([
      ('users', []),
      ('users', [('seen', '>=', t - d)]),
      ('users', [('seen', '>=', t - 7 * d)]),
      ('users', [('seen', '>=', t - 30 * d)]),
      ('videos', []),
      ('videos', [('hidden', '==', false)]),
      ('msgs', [('wait', '==', true)]),
      ('pics', [('state', '==', 'wait')]),
      ('staff', []),
      ('contrib', [('state', '==', 'wait')]),
    ]);
    return AppStats(at: t, users: r[0], activeDay: o.activeDay, activeWeek: r[2], days: o.days, daysTitle: o.daysTitle, groups: [
      StatGroup('المنشور في التطبيق', [Stat('مقاطع ظاهرة', r[5]), Stat('مقاطع مخفية', r[4] == null || r[5] == null ? null : r[4]! - r[5]!)]),
      StatGroup('الحسابات', [Stat('كل المسجّلين', r[0]), Stat('فتحوه في 24 ساعة', r[1]), Stat('فتحوه في 7 أيام', r[2]), Stat('فتحوه في 30 يومًا', r[3])],
          note: 'لمن سجّل حسابًا فقط. ولا يظهر عدد الجدد، لأن التطبيق يغيّر تاريخ التسجيل كلما دخل صاحبه من جديد.'),
      ...o.groups,
      StatGroup('الإدارة', [Stat('رسائل تنتظر', r[6]), Stat('صور للمراجعة', r[7]), Stat('المشرفون', r[8]), Stat('طلبات المساهمة', r[9])]),
    ]);
  }

  @override
  bool get hasNotice => true;
  @override
  Future<String> notice() async {
    final a = await f.get('meta/announce');
    return a?['on'] == true ? _s(a?['t']) : '';
  }

  @override
  Future<void> setNotice(String text) => f.commit([
        Put('meta/announce', text.isEmpty ? {'on': false, 'at': _now} : {'on': true, 't': text, 'from': _now, 'until': 0, 'id': _now, 'at': _now, 'by': f.uid},
            merge: false)
      ]);

  @override
  bool get hasHelpers => true;
  @override
  Future<List<Helper>> helpers() async => [
        for (final d in await f.query('staff', limit: 100))
          Helper(_s(d['id']), _s(d['name']), d['off'] == true ? 'موقوف' : '${(d['perms'] as Map? ?? const {}).values.where((x) => x == true).length} صلاحيات')
      ];
  @override
  Future<void> dropHelper(Helper h) => f.commit([Put.delete('staff/${h.id}')]);
}

// ================================================================ منتقيات الشعر

class MuntaqayatBridge extends Bridge {
  MuntaqayatBridge(super.app, super.f);

  static const _kinds = {'fix': 'اقتراح تصحيح', 'suggest': 'اقتراح', 'pic': 'صورة', 'bg': 'خلفية', 'delete': 'طلب حذف الحساب'};

  @override
  Future<List<Thread>> threads() async {
    final r = await Future.wait([f.query('messages', orderBy: 'at', desc: true, limit: 120), f.query('dms', orderBy: 'at', desc: true, limit: 60)]);
    final by = <String, List<Doc>>{};
    for (var i = 0; i < 2; i++) {
      for (final m in r[i]) {
        if (m['gone'] != null || m['del'] != null) continue;
        by.putIfAbsent('${i == 1 ? 'dms' : 'messages'}:${m['uid']}', () => []).add(m);
      }
    }
    return [
      for (final e in by.entries)
        Thread(app.id, e.key,
            name: _s(e.value.first['name']),
            no: _s(e.value.first['publicId']),
            last: _s(e.value.first['text']).isEmpty ? 'أرسل صورة' : _s(e.value.first['text']),
            at: [_n(e.value.first['at']), _n(e.value.first['replyAt'])].reduce((a, b) => a > b ? a : b),
            waiting: _s(e.value.first['reply']).isEmpty,
            answered: _s(e.value.first['reply']).isNotEmpty,
            answeredAt: _n(e.value.first['replyAt']),
            by: ((e.value.first['replies'] as List?)?.lastOrNull as Map?)?['r'] == 'mod' ? 'أحد المشرفين' : '',
            tag: e.key.startsWith('dms') ? 'رسالة خاصة' : (_kinds[e.value.first['kind']] ?? ''),
            docs: e.value)
    ];
  }

  @override
  Future<List<Bubble>> open(Thread t) async {
    final out = <Bubble>[];
    for (final m in t.docs.reversed) {
      out.add(Bubble(_s(m['text']).isEmpty ? 'أرسل صورة، تراها في التطبيق' : _s(m['text']), _n(m['at'])));
      final gone = m['rdel'] as Map? ?? const {};
      final l = m['replies'] as List? ?? const [];
      for (final x in l) {
        if (gone.containsKey('${(x as Map)['at']}')) continue;
        out.add(Bubble(_s(x['text']), _n(x['at']), mine: true, who: x['r'] == 'mod' ? 'أحد المشرفين' : ''));
      }
      if (l.isEmpty && _s(m['reply']).isNotEmpty) out.add(Bubble(_s(m['reply']), _n(m['replyAt']), mine: true));
    }
    return out..sort((a, b) => a.at.compareTo(b.at));
  }

  @override
  Future<void> reply(Thread t, String text) async {
    final now = _now, m = t.docs.first;
    await f.commit([
      Put(
          '${t.key.split(':').first}/${m['id']}',
          {
            'reply': text,
            'replyAt': now,
            'replies': AddTo([
              {'text': text, 'at': now, 'r': 'dev'}
            ])
          },
          mustExist: true)
    ]);
    m['reply'] = text;
    m['replyAt'] = now;
    m['replies'] = [
      ...(m['replies'] as List? ?? const []),
      {'text': text, 'at': now, 'r': 'dev'}
    ];
  }

  @override
  Future<List<Report>> reports() async => [
        for (final d in await f.query('reports', orderBy: 'at', desc: true, limit: 200))
          if (d['closed'] != true)
            Report(app.id, _s(d['id']), title: 'بلاغ على ${_s(d['kind']).isEmpty ? 'مشاركة' : _what(_s(d['kind']))}', text: _s(d['text']), by: _s(d['byName']), at: _n(d['at']), acts: [
              Act('عولج', () => _settle(d, 'عولج')),
              Act('لا مخالفة', () => _settle(d, 'لا مخالفة')),
            ])
      ];
  static String _what(String k) => const {'quote': 'اقتباس', 'forum': 'رسالة في المنتدى', 'voice': 'إلقاء', 'user': 'قارئ', 'bg': 'خلفية', 'poem': 'قصيدة'}[k] ?? k;
  Future<void> _settle(Doc d, String v) =>
      f.commit([Put('reports/${d['id']}', {'closed': true, 'closedAt': _now, 'verdict': v, 'handledBy': 'المطوّر', 'handledAt': _now}, mustExist: true)]);

  @override
  Future<AppStats> stats() async {
    final n = DateTime.now(), t = DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(2024, 1, 1)).inDays;
    final r = await counts([
      ('users', []),
      ('users', [('lastDay', '==', t)]),
      ('users', [('lastDay', '>=', t - 6)]),
      ('users', [('lastDay', '>=', t - 29)]),
      ('users', [('joinedDay', '==', t)]),
      ('users', [('joinedDay', '>=', t - 6)]),
      ('users', [('joinedDay', '>=', t - 29)]),
      ('users', [('plus', '==', true)]),
      ('quotes', []),
      ('voices', [('status', '==', 'pending')]),
      ('backgrounds', [('status', '==', 'pending')]),
      ('orders', [('status', '==', 'جديد')]),
      for (var i = kDays - 1; i >= 0; i--) ('users', [('joinedDay', '==', t - i)]),
    ]);
    return AppStats(at: _now, users: r[0], newWeek: r[5], activeDay: r[1], activeWeek: r[2], daysTitle: 'المسجّلون الجدد كل يوم', days: [
      for (var i = 0; i < kDays; i++) DayPoint(_back(kDays - 1 - i), r[12 + i] ?? 0)
    ], groups: [
      StatGroup('القرّاء', [Stat('كل المسجّلين', r[0]), Stat('جدد اليوم', r[4]), Stat('جدد 7 أيام', r[5]), Stat('جدد 30 يومًا', r[6])]),
      StatGroup('من فتحوا التطبيق', [Stat('اليوم', r[1]), Stat('آخر 7 أيام', r[2]), Stat('آخر 30 يومًا', r[3]), Stat('المشتركون', r[7])]),
      StatGroup('الإدارة', [Stat('الاقتباسات', r[8]), Stat('إلقاء ينتظر', r[9]), Stat('خلفيات تنتظر', r[10]), Stat('طلبات جديدة', r[11])]),
    ]);
  }

  @override
  bool get hasNotice => true;
  @override
  Future<String> notice() async {
    try {
      final a = jsonDecode(_s((await f.get('config/app'))?['ann'])) as Map;
      return a['on'] == true ? _s(a['text']) : '';
    } on FormatException {
      return '';
    }
  }

  @override
  Future<void> setNotice(String text) => f.commit([
        Put('config/app', {'ann': jsonEncode({'text': text, 'on': text.isNotEmpty, 'from': 0, 'until': 0, 'id': '$_now'})}, mustExist: true)
      ]);

  @override
  bool get hasHelpers => true;
  @override
  Future<List<Helper>> helpers() async {
    final r = await Future.wait([f.get('config/mods'), f.get('config/app')]);
    var names = const {};
    try {
      names = jsonDecode(_s(r[1]?['modNames'])) as Map;
    } catch (_) {}
    return [
      for (final e in (r[0]?['list'] as Map? ?? const {}).entries)
        Helper('${e.key}', _s(names[e.key]).isEmpty ? '${e.key}' : _s(names[e.key]), (e.value as List).isEmpty ? 'موقوف' : '${(e.value as List).length} صلاحيات')
    ];
  }

  /// Their templates and dates live together in the app itself, so they are only shown here.
  @override
  Future<void> dropHelper(Helper h) => throw const FireError('IN_APP', '');
}

// ================================================================ ابن الشابرة، وسلمان العماد

class SheikhBridge extends Bridge {
  SheikhBridge(super.app, super.f);

  @override
  Future<List<Thread>> threads() async {
    final by = <String, List<Doc>>{};
    for (final m in await f.query('questions', orderBy: 'at', desc: true, limit: 100)) {
      by.putIfAbsent(_s(m['uid']), () => []).add(m);
    }
    return [
      for (final e in by.entries)
        Thread(app.id, e.key,
            name: _s(e.value.firstWhere((x) => _s(x['name']).isNotEmpty, orElse: () => const {'name': 'سائل'})['name']),
            last: _s(e.value.first['text']).isEmpty ? _s(e.value.first['reply']) : _s(e.value.first['text']),
            at: _n(e.value.first['at']),
            waiting: e.value.any((x) => x['status'] == 'new'),
            answered: e.value.every((x) => x['status'] != 'new') && _s(e.value.first['reply']).isNotEmpty,
            answeredAt: _n(e.value.first['replyAt']),
            tag: 'سؤال للشيخ',
            forSheikh: true,
            docs: e.value)
    ];
  }

  @override
  Future<List<Bubble>> open(Thread t) async => [
        for (final m in t.docs.reversed) ...[
          if (_s(m['text']).isNotEmpty) Bubble(_s(m['text']), _n(m['at'])),
          if (_s(m['reply']).isNotEmpty) Bubble(_s(m['reply']), _n(m['replyAt']), mine: true, who: 'جواب الشيخ'),
        ]
      ];

  Doc? _waits(Thread t) {
    for (final m in t.docs.reversed) {
      if (m['status'] == 'new') return m;
    }
    return null;
  }

  @override
  bool canReply(Thread t) => _waits(t) != null;
  @override
  String note(Thread t) => canReply(t) ? 'هذا سؤال للشيخ: ما تكتبه هنا يصل إلى السائل جوابًا منه.' : 'أُجيب عن أسئلته كلها.';

  @override
  Future<void> reply(Thread t, String text) async {
    final m = _waits(t)!;
    await f.commit([
      Put('questions/${m['id']}', {'reply': text, 'status': 'answered', 'published': false, 'refId': '', 'replyAt': const ServerTime()}, mustExist: true),
      Put('log/${Fire.newId()}', {'by': f.email, 'action': 'رد خاص على سؤال', 'target': _cut(_s(m['text']), 120), 'at': const ServerTime()}, merge: false),
    ]);
    m
      ..['reply'] = text
      ..['status'] = 'answered'
      ..['replyAt'] = _now;
  }

  @override
  Future<List<Report>> reports() async => [
        for (final d in await f.query('reports', orderBy: 'at', desc: true, limit: 100))
          Report(app.id, _s(d['id']),
              title: d['answerId'] == 'suggestion' ? 'رسالة إلى المطوّر' : 'ملاحظة على: ${_s(d['title'])}',
              text: _s(d['note']),
              by: _s(d['by']),
              email: _s(d['by']).contains('@') ? _s(d['by']) : '',
              at: _n(d['at']),
              acts: [Act('أغلقها', () => f.commit([Put.delete('reports/${d['id']}')]), ask: 'تُحذف من قائمة البلاغات في التطبيق أيضًا.')])
      ];

  @override
  Future<AppStats?> openStats() => openOf(app);

  /// The counts file the server writes four times a day: open to read without signing in.
  static Future<AppStats> openOf(AppDef a) async {
    final r = await http
        .get(Uri.parse('https://raw.githubusercontent.com/$kOwner/${a.repo}/media/views.json?t=${_now ~/ 600000}'))
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw FireError('${r.statusCode}', 'views');
    final m = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
    final rd = m['readers'] as Map? ?? const {};
    int on(DateTime d) => _n(rd['${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}']);
    var views = 0, good = 0, bad = 0;
    final v = m['v'] as Map? ?? const {};
    for (final x in v.values) {
      final l = x as List;
      views += _n(l[0]);
      if (l.length > 1) good += _n(l[1]);
      if (l.length > 2) bad += _n(l[2]);
    }
    final u = DateTime.now().toUtc(), days = [for (var i = kDays - 1; i >= 0; i--) DateTime(u.year, u.month, u.day - i)];
    final week = [for (final d in days.sublist(kDays - 7)) on(d)].fold<int>(0, (p, e) => p + e);
    return AppStats(at: _now, activeDay: on(days.last), daysTitle: 'القرّاء كل يوم', days: [
      for (final d in days) DayPoint(d, on(d))
    ], groups: [
      StatGroup('القرّاء', [Stat('اليوم حتى الآن', on(days.last)), Stat('أمس', on(days[kDays - 2])), Stat('زيارات 7 أيام', week), Stat('المشاركات', _n(m['shares']))],
          note: 'كل جهاز يُحسب مرة في اليوم. ويحدّث الخادم هذه الأرقام 4 مرات يوميًا، فرقم اليوم متأخر ساعات.'),
      StatGroup('الأجوبة', [Stat('المشاهدات', views), Stat('أجوبة قُرئت', v.length), Stat('نفعهم', good), Stat('لم ينفعهم', bad)]),
    ]);
  }

  @override
  Future<AppStats> stats() async {
    AppStats? o;
    try {
      o = await openOf(app);
    } catch (_) {}
    final r = await counts([('answers', []), ('questions', []), ('questions', [('status', '==', 'new')]), ('reports', []), ('admins', []), ('quizUsers', []), ('searchMisses', [])]);
    int? members;
    try {
      members = (await f.get('adminData/members_meta'))?['count'] as int?;
    } catch (_) {}
    return AppStats(at: _now, users: members, activeDay: o?.activeDay, days: o?.days ?? const [], daysTitle: o?.daysTitle ?? '', groups: [
      ...?o?.groups,
      StatGroup('الأسئلة', [Stat('كل الأسئلة', r[1]), Stat('تنتظر الجواب', r[2]), Stat('منشور في التطبيق', r[0]), Stat('بحث بلا نتيجة', r[6])]),
      StatGroup('الإدارة', [Stat('المسجّلون', members), Stat('في الأسئلة التفاعلية', r[5]), Stat('البلاغات', r[3]), Stat('المشرفون', r[4])]),
    ]);
  }

  @override
  bool get hasNotice => true;
  @override
  Future<String> notice() async {
    final a = await f.get('config/announcement');
    return a?['active'] == true ? _s(a?['text']) : '';
  }

  @override
  Future<void> setNotice(String text) => f.commit([
        Put('config/announcement', {'text': text, 'active': text.isNotEmpty, 'by': f.email, 'from': 0, 'to': 0}),
        const Put('answers/_ver', {'at': ServerTime()}, merge: false),
        Put('log/${Fire.newId()}', {'by': f.email, 'action': text.isEmpty ? 'إزالة الإعلان' : 'نشر إعلان', 'target': _cut(text, 120), 'at': const ServerTime()}, merge: false),
      ]);

  @override
  bool get hasHelpers => true;
  @override
  Future<List<Helper>> helpers() async => [
        for (final d in await f.query('admins', limit: 100)) Helper(_s(d['id']), _s(d['id']), d['owner'] == true ? 'صاحب التطبيق' : (d['role'] == 'editor' ? 'محرّر' : 'مشرف كامل'))
      ];
  @override
  Future<void> dropHelper(Helper h) => f.commit([Put.delete('admins/${h.id}')]);
}

// ================================================================ صدى السلفية، وموفق العودي

class SadaBridge extends Bridge {
  SadaBridge(super.app, super.f);

  /// Who wrote last, kept by the time of the last word so each conversation is asked once.
  final Map<String, (int, bool)> _lastMine = {};

  @override
  Future<List<Thread>> threads() async {
    final l = await f.query('threads', orderBy: 'at', desc: true, limit: 80);
    // The app marks a letter «seen» as soon as it is opened, so whoever wrote last is looked at instead:
    // a letter that was opened and never answered must not be lost.
    var asked = 0;
    await Future.wait([
      for (final d in l)
        if (d['su'] != true && d['uu'] != true && _lastMine[d['id']]?.$1 != _n(d['at']) && asked++ < 40)
          f.query('threads/${d['id']}/msgs', orderBy: 'at', desc: true, limit: 1).then((m) {
            if (m.isNotEmpty) _lastMine['${d['id']}'] = (_n(d['at']), m.first['by'] == 's');
          }, onError: (_) {})
    ]);
    return [
      for (final d in l)
        () {
          final mine = d['uu'] == true || (d['su'] != true && (_lastMine[d['id']]?.$2 ?? true));
          return Thread(app.id, _s(d['id']),
              name: _s(d['name']),
              last: _s(d['last']),
              at: _n(d['at']),
              waiting: !mine,
              openedOnly: !mine && d['su'] != true,
              answered: mine,
              answeredAt: mine ? _n(d['at']) : 0,
              read: mine ? d['uu'] != true : null);
        }()
    ];
  }

  @override
  Future<int?> peek(Thread t) async => _n((await f.get('threads/${t.key}'))?['at']);

  @override
  Future<List<Bubble>> open(Thread t) async => [
        for (final m in (await f.query('threads/${t.key}/msgs', orderBy: 'at', desc: true, limit: 200)).reversed)
          Bubble(_s(m['t']), _n(m['at']), mine: m['by'] == 's', who: m['by'] == 's' && m['uid'] != f.uid ? _s(m['n']) : '')
      ];

  String? _name;
  @override
  Future<void> reply(Thread t, String text) async {
    _name ??= _s((await f.get('users/${f.uid}'))?['name']);
    await f.commit([
      Put('threads/${t.key}/msgs/${Fire.newId()}',
          {'t': _cut(text, 2000), 'by': 's', 'n': _name!.isEmpty ? 'الإدارة' : _name, 'uid': f.uid, 'at': const ServerTime()},
          merge: false),
      Put('threads/${t.key}', {'last': _cut(text, 120), 'at': const ServerTime(), 'uu': true, 'su': false}),
    ]);
  }

  @override
  Future<List<Report>> reports() async => [
        for (final d in await f.query('forum_reports', orderBy: 'at', desc: true, limit: 100))
          Report(app.id, _s(d['id']), title: 'بلاغ على مشاركة ${_s(d['n'])}', text: _s(d['t']), by: _s(d['byn']), at: _n(d['at']), acts: [
            if (_s(d['mid']).isNotEmpty)
              Act('احذف المشاركة', () => f.commit([Put.delete('forum/${d['mid']}'), Put.delete('forum_reports/${d['id']}')]),
                  danger: true, ask: 'تُحذف المشاركة من منتدى ${app.name} نهائيًا.'),
            Act('تجاهل البلاغ', () => f.commit([Put.delete('forum_reports/${d['id']}')])),
          ])
      ];

  @override
  Future<AppStats?> openStats() => openOf(app);

  /// The app's server counts by itself: open to read without signing in.
  static Future<AppStats> openOf(AppDef a) async {
    final r = await http.get(Uri.parse(a.api)).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw FireError('${r.statusCode}', 'stats');
    final m = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
    Stat s(String l, String k) => Stat(l, m[k] as num?);
    final wk = m['week'] as List? ?? const [];
    final groups = [
      StatGroup('اليوم', [s('فتح التطبيق', 'opensToday'), s('تشغيل الدروس', 'playsToday'), s('عمليات البحث', 'searchToday'), s('أسئلة المساعد', 'aiToday')], note: 'مرات لا أشخاص: من فتح التطبيق 3 مرات يُحسب 3.'),
      StatGroup('منذ البداية', [s('فتح التطبيق', 'opens'), s('تشغيل الدروس', 'plays'), s('كل الدروس', 'lessons'), s('في التطبيق منها', 'pub')]),
      StatGroup('المكتبة', [s('المشايخ', 'sheikhs'), s('السلاسل', 'series'), s('المتابعات', 'follows'), s('البثوث', 'lives')]),
    ];
    return AppStats(
      at: _now,
      daysTitle: wk.isEmpty ? '' : 'مرات فتح التطبيق كل يوم',
      days: [for (final x in wk) if (x is List && x.length > 2) DayPoint(DateTime.parse('${x[0]}'), _n(x[2]))],
      groups: [
        for (final g in groups)
          if (g.items.any((x) => x.value != null)) StatGroup(g.title, [for (final x in g.items) if (x.value != null) x], note: g.note)
      ],
    );
  }

  @override
  Future<AppStats> stats() async {
    AppStats? o;
    try {
      o = await openOf(app);
    } catch (_) {}
    int? joined;
    try {
      joined = _n((await f.get('meta/counter'))?['n']);
    } catch (_) {}
    final r = await counts([
      ('users', [('at', '>=', _day0)]),
      ('users', [('at', '>=', _back(6))]),
      ('threads', []),
      ('threads', [('su', '==', true)]),
      ('forum', []),
      ('forum_reports', []),
      ('staff', []),
      ('staff_req', []),
    ]);
    return AppStats(at: _now, users: joined, newWeek: r[1], activeDay: o?.activeDay, days: o?.days ?? const [], daysTitle: o?.daysTitle ?? '', groups: [
      StatGroup('الحسابات', [Stat('كل المسجّلين', joined), Stat('جدد اليوم', r[0]), Stat('جدد 7 أيام', r[1]), Stat('راسلوا الإدارة', r[2])]),
      ...?o?.groups,
      StatGroup('الإدارة', [Stat('رسائل تنتظر', r[3]), Stat('مشاركات المنتدى', r[4]), Stat('البلاغات', r[5]), Stat('المشرفون', r[6]), Stat('طلبات الإشراف', r[7])]),
    ]);
  }

  @override
  bool get hasNotice => true;
  @override
  Future<String> notice() async => _s((await f.get('meta/notice'))?['text']);
  @override
  Future<void> setNotice(String text) => f.commit([
        Put('meta/notice', {'text': text, 'stamp': _now, 'by': 'المطوّر'}),
        Put('staff_log/${Fire.newId()}', {'uid': f.uid, 'n': 'المطوّر', 'a': 'إعلان', 'd': text.isEmpty ? 'أزال الإعلان' : _cut(text, 200), 'at': const ServerTime()}, merge: false),
      ]);

  @override
  bool get hasHelpers => true;
  @override
  Future<List<Helper>> helpers() async => [
        for (final d in await f.query('staff', limit: 100)) Helper(_s(d['id']), _s(d['name']), d['role'] == 'gen' ? 'مشرف عام' : (d['live'] == true ? 'مشرف، وله البث' : 'مشرف'))
      ];
  @override
  Future<void> dropHelper(Helper h) => f.commit([Put.delete('staff/${h.id}')]);
}

// ================================================================ مكتبة العلماء

class LibraryBridge extends Bridge {
  LibraryBridge(super.app, super.f);

  @override
  Future<List<Thread>> threads() async {
    final by = <String, List<Doc>>{};
    for (final m in await f.query('msgs', orderBy: 'at', desc: true, limit: 100)) {
      by.putIfAbsent(_s(m['uid']), () => []).add(m);
    }
    return [
      for (final e in by.entries)
        Thread(app.id, e.key,
            name: _s(e.value.first['name']), no: _s(e.value.first['pid']), last: _s(e.value.first['text']), at: _n(e.value.first['at']), waiting: e.value.any((x) => _s(x['reply']).isEmpty), answered: e.value.every((x) => _s(x['reply']).isNotEmpty), docs: e.value)
    ];
  }

  @override
  Future<List<Bubble>> open(Thread t) async => [
        for (final m in t.docs.reversed) ...[
          Bubble(_s(m['text']), _n(m['at'])),
          if (_s(m['reply']).isNotEmpty) Bubble(_s(m['reply']), 0, mine: true),
        ]
      ];

  /// The app keeps one answer for each letter: the oldest unanswered one is answered first.
  Doc? _waits(Thread t) {
    for (final m in t.docs.reversed) {
      if (_s(m['reply']).isEmpty) return m;
    }
    return null;
  }

  @override
  bool canReply(Thread t) => _waits(t) != null;
  @override
  String note(Thread t) => canReply(t) ? '' : 'هذا التطبيق يقبل ردًّا واحدًا لكل رسالة، وقد رددت على رسائله كلها.';

  @override
  Future<void> reply(Thread t, String text) async {
    final m = _waits(t)!;
    await f.commit([Put('msgs/${m['id']}', {'reply': text}, mustExist: true)]);
    m['reply'] = text;
  }

  @override
  Future<List<Report>> reports() async => [
        for (final d in await f.query('reports', orderBy: 'at', desc: true, limit: 200))
          Report(app.id, _s(d['id']), title: _s(d['reason']).isEmpty ? 'بلاغ على فائدة' : _s(d['reason']), text: _s(d['text']), by: 'نشرها ${_s(d['authorName'])}، وأبلغ ${_s(d['name'])}', at: _n(d['at']), acts: [
            if (_s(d['post']).isNotEmpty)
              Act('احذف الفائدة', () => f.commit([Put.delete('posts/${d['post']}'), Put.delete('reports/${d['id']}')]), danger: true, ask: 'تُحذف الفائدة من المكتبة نهائيًا.'),
            Act('أغلق البلاغ', () => f.commit([Put.delete('reports/${d['id']}')])),
          ])
      ];

  @override
  Future<AppStats> stats() async {
    final d0 = _day0.millisecondsSinceEpoch;
    final r = await counts([
      ('users', []),
      ('users', [('at', '>=', d0)]),
      ('users', [('at', '>=', _back(6).millisecondsSinceEpoch)]),
      ('users', [('at', '>=', _back(29).millisecondsSinceEpoch)]),
      ('posts', []),
      ('posts', [('at', '>=', d0)]),
      ('msgs', [('reply', '==', '')]),
      ('reports', []),
    ]);
    return AppStats(at: _now, users: r[0], newWeek: r[2], groups: [
      StatGroup('الحسابات', [Stat('كل المسجّلين', r[0]), Stat('جدد اليوم', r[1]), Stat('جدد 7 أيام', r[2]), Stat('جدد 30 يومًا', r[3])]),
      StatGroup('الفوائد', [Stat('كل الفوائد', r[4]), Stat('فوائد اليوم', r[5]), Stat('رسائل تنتظر', r[6]), Stat('البلاغات', r[7])]),
    ]);
  }
}

// ================================================================ دفتر الحسابات

class LedgerBridge extends Bridge {
  LedgerBridge(super.app, super.f);

  @override
  Future<List<Thread>> threads() async => [
        for (final d in await f.query('requests', orderBy: 'at', desc: true, limit: 50))
          Thread(app.id, _s(d['id']),
              name: _s(d['name']),
              no: _n(d['num']) > 0 ? '${_n(d['num'])}' : '',
              last: _s(d['text']),
              at: _n(d['at']),
              waiting: d['open'] == true,
              answered: d['open'] != true,
              by: '',
              tag: d['open'] == true ? 'طلب فتح المجاني' : (d['granted'] == true ? 'قبلتَ طلبه' : 'أغلقتَ طلبه'),
              docs: [d])
      ];
  @override
  Future<List<Bubble>> open(Thread t) async => [Bubble(t.last, t.at)];
  @override
  bool canReply(Thread t) => false;
  @override
  String note(Thread t) => 'كتب ${_n(t.docs.first['w'])} قيدًا، وعنده ${_n(t.docs.first['p'])} شخصًا. لا مراسلة في هذا التطبيق، وإنما تقبل الطلب أو تغلقه.';
  @override
  List<Act> acts(Thread t) => !t.waiting
      ? const []
      : [
        Act('افتح له المجاني', () => f.commit([Put('users/${t.key}', {'grant': true}, mustExist: true), Put('requests/${t.key}', {'open': false, 'granted': true}, mustExist: true)]),
            ask: 'يصير الدفتر مفتوحًا له بلا اشتراك.'),
        Act('أغلق الطلب', () => f.commit([Put('requests/${t.key}', {'open': false}, mustExist: true)])),
      ];

  @override
  Future<AppStats> stats() async {
    final now = DateTime.now();
    final r = await counts([
      ('users', []),
      ('users', [('at', '>=', _day0)]),
      ('users', [('at', '>=', _back(6))]),
      ('users', [('at', '>=', _back(29))]),
      ('users', [('sub', '==', true)]),
      ('users', [('plan', '==', 'm')]),
      ('users', [('plan', '==', 'y')]),
      ('users', [('plan', '==', 'g')]),
      ('users', [('lapsed', '==', true)]),
      ('requests', [('open', '==', true)]),
      for (var i = kDays - 1; i >= 0; i--) ('users', [('at', '>=', _back(i)), ('at', '<', DateTime(now.year, now.month, now.day - i + 1))]),
    ]);
    return AppStats(at: _now, users: r[0], newWeek: r[2], daysTitle: 'المسجّلون الجدد كل يوم', days: [
      for (var i = 0; i < kDays; i++) DayPoint(_back(kDays - 1 - i), r[10 + i] ?? 0)
    ], groups: [
      StatGroup('الحسابات', [Stat('كل المسجّلين', r[0]), Stat('جدد اليوم', r[1]), Stat('جدد 7 أيام', r[2]), Stat('جدد 30 يومًا', r[3])]),
      StatGroup('الاشتراك', [Stat('المشتركون', r[4]), Stat('شهري', r[5]), Stat('سنوي', r[6]), Stat('مفتوح مجانًا', r[7]), Stat('انتهى اشتراكهم', r[8]), Stat('طلبات تنتظر', r[9])]),
    ]);
  }

  @override
  bool get hasNotice => true;
  @override
  Future<String> notice() async => _s(((await f.get('meta/config'))?['news'] as Map?)?['t']);
  @override
  Future<void> setNotice(String text) => f.commit([
        Put('meta/config', {'news': {'t': text, 'to': 'all', 'at': _now}})
      ]);
}

// ================================================================ الشيخ فيصل الحاشدي

/// This app keeps everything in its own service. He enters with the e-mail and password of his account
/// there; the service asks Google whose e-mail it is, and knows the developer by it.
class HashidiBridge extends Bridge {
  HashidiBridge(super.app, super.f);
  static const _api = 'https://alhashidi-books.www774475437.workers.dev/api';

  @override
  String get linkKind => 'mail';
  @override
  bool get usesFire => false;

  Future<Map<String, dynamic>> call(String method, String path, [Map<String, dynamic>? body]) async {
    final req = http.Request(method, Uri.parse('$_api$path'));
    if (secret.isNotEmpty) req.headers['x-key'] = secret;
    if (body != null) {
      req.headers['content-type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    late http.Response res;
    try {
      res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 20)));
    } catch (_) {
      throw const FireError('NETWORK', '');
    }
    Map<String, dynamic> d = {};
    try {
      d = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {}
    if (res.statusCode == 401) throw const FireError('UNAUTHENTICATED', '');
    if (res.statusCode >= 300) throw FireError(res.statusCode == 403 ? 'PERMISSION_DENIED' : '${res.statusCode}', '${d['error'] ?? ''}');
    return d;
  }

  @override
  Future<String?> afterSignIn() async {
    final had = secret;
    try {
      if (secret.isEmpty) secret = '${(await call('POST', '/hello', {'name': ''}))['key'] ?? ''}';
      final r = await call('POST', '/mail', {'idToken': await f.idToken()});
      if (r['verified'] != true) return 'بريدك في هذا التطبيق لم يُؤكَّد بعد. افتح رسالة التأكيد التي وصلتك منه ثم أعد المحاولة.';
      if ((r['me'] as Map?)?['role'] != 'dev') {
        await beforeSignOut();
        return 'هذا البريد ليس بريد المطوّر في تطبيق الشيخ فيصل.';
      }
      return null;
    } on FireError catch (e) {
      if (had.isEmpty) secret = '';
      return e.message.isNotEmpty ? e.message : e.ar;
    }
  }

  @override
  Future<void> beforeSignOut() async {
    try {
      if (secret.isNotEmpty) await call('POST', '/mail/out', {});
    } catch (_) {}
    secret = '';
  }

  @override
  Future<AppStats> stats() async {
    final m = await call('GET', '/stats');
    int? n(String k) => (m[k] as num?)?.toInt();
    return AppStats(at: _now, users: n('accounts'), activeDay: n('seen'), activeWeek: n('week'), groups: [
      StatGroup('الحسابات', [Stat('كل الحسابات', n('accounts')), Stat('جدد اليوم', n('today')), Stat('فتحوه اليوم', n('seen')), Stat('فتحوه في 7 أيام', n('week'))],
          note: 'كل جوال يفتح التطبيق يُعطى حسابًا، سجّل ببريده أو لم يسجّل.'),
      StatGroup('اسأل الشيخ', [Stat('كل الأسئلة', n('q')), Stat('تنتظر الجواب', n('open')), Stat('أُجيبت', n('answered')), Stat('أسئلة اليوم', n('qToday'))]),
      StatGroup('المحتوى', [Stat('الإعجابات', n('likes')), Stat('الدرر', n('durar')), Stat('كتب مضافة', n('books')), Stat('المشرفون', n('staff')), Stat('المحظورون', n('blocked'))]),
    ]);
  }

  @override
  bool get hasNotice => true;
  @override
  Future<String> notice() async => _s(((await call('GET', '/me'))['config'] as Map?)?['word']);

  /// «كلمة الشيخ لمن يسأل»: the line shown above the asking box.
  @override
  Future<void> setNotice(String text) => call('PUT', '/config', {'word': text});

  @override
  bool get hasHelpers => true;
  @override
  Future<List<Helper>> helpers() async => [
        for (final x in ((await call('GET', '/staff'))['list'] as List? ?? const []))
          if ((x as Map)['role'] != 'dev')
            Helper('${x['id']}', _s(x['name']).isEmpty ? (_s(x['email']).isEmpty ? 'رقم ${x['id']}' : _s(x['email'])) : _s(x['name']), x['role'] == 'sheikh' ? 'الشيخ' : 'مشرف')
      ];

  /// Their permissions are set inside the app, where each has his own.
  @override
  Future<void> dropHelper(Helper h) => throw const FireError('IN_APP', '');
}

// ================================================================ ترجمة المسجد

/// Its numbers open with the developer's code, the same one he types in the app's own developer box.
class MasjidBridge extends Bridge {
  MasjidBridge(super.app, super.f);
  static const _api = 'https://masjid-translate-api.www774475437.workers.dev';

  @override
  String get linkKind => 'code';
  @override
  bool get usesFire => false;

  Future<Map<String, dynamic>> read() async {
    late http.Response r;
    try {
      r = await http.get(Uri.parse('$_api/dev-stats?code=${Uri.encodeQueryComponent(secret)}')).timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const FireError('NETWORK', '');
    }
    if (r.statusCode == 403) throw const FireError('FORBIDDEN', '');
    if (r.statusCode != 200) throw FireError('${r.statusCode}', '');
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  @override
  Future<String?> afterSignIn() async {
    try {
      await read();
      return null;
    } on FireError catch (e) {
      return e.ar;
    }
  }

  @override
  Future<AppStats> stats() async {
    final m = await read(), l = [for (final x in m['months'] as List? ?? const []) x as Map];
    int n(Map x, String k) => _n(x[k]);
    final now = l.where((x) => x['month'] == m['now']).firstOrNull ?? const {};
    int all(String k) => l.fold(0, (a, x) => a + n(x, k));
    return AppStats(at: _now, groups: [
      StatGroup('هذا الشهر', [Stat('بثوث فُتحت', n(now, 'rooms')), Stat('متابعون دخلوا', n(now, 'watch')), Stat('أعلى حضور معًا', n(now, 'peak')), Stat('جمل تُرجمت', n(now, 'segs'))],
          note: 'حدّ الشهر ${_n(m['limit'])} متابع، حتى يبقى البث داخل المجاني.'),
      StatGroup('منذ البداية', [Stat('بثوث', all('rooms')), Stat('متابعون', all('watch')), Stat('جمل تُرجمت', all('segs')), Stat('أشهر فيها بث', l.length)]),
    ]);
  }
}

