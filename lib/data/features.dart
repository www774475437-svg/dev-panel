import 'dart:convert';

import 'package:http/http.dart' as http;

import '../services/fire.dart';
import 'apps.dart';
import 'bridges.dart';
import 'models.dart';

int _n(Object? v) => v is num ? v.toInt() : 0;
String _s(Object? v) => v == null ? '' : '$v'.trim();
String _cut(String t, int n) => t.length > n ? '${t.substring(0, n)}…' : t;
int get _now => DateTime.now().millisecondsSinceEpoch;
DateTime _back(int days) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day - days);
}

String _ago(Object? ms) {
  final t = _n(ms);
  if (t <= 0) return '';
  final m = (_now - t) ~/ 60000;
  if (m < 1) return 'الآن';
  if (m < 60) return 'قبل $m د';
  if (m < 1440) return 'قبل ${m ~/ 60} س';
  final d = DateTime.fromMillisecondsSinceEpoch(t);
  return m < 2880 ? 'أمس' : '${d.day}/${d.month}';
}

String _mins(int m) => m < 60 ? '$m د' : '${m ~/ 60} س ${m % 60} د';

Future<Object?> _json(String url, {Map<String, String>? headers}) async {
  late http.Response r;
  try {
    r = await http.get(Uri.parse(url), headers: headers).timeout(const Duration(seconds: 25));
  } catch (_) {
    throw const FireError('NETWORK', '');
  }
  if (r.statusCode != 200) throw FireError(r.statusCode == 401 || r.statusCode == 403 ? 'PERMISSION_DENIED' : '${r.statusCode}', '');
  return jsonDecode(utf8.decode(r.bodyBytes));
}

/// What each app has of its own, read the way the app's own developer box reads it.
List<Feature> featuresOf(Bridge b) => switch (b.app.id) {
      'tibyan' => _tibyan(b),
      'chroma' => _chroma(b),
      'muntaqayat' => _muntaqayat(b),
      'ibnshabira' || 'salman' => _sheikh(b),
      'sada' || 'alaudi' => _sada(b),
      'library' => _library(b),
      'ledger' => _ledger(b),
      'alhashidi' => _hashidi(b as HashidiBridge),
      'masjid' => _masjid(b as MasjidBridge),
      _ => const [],
    };

// ================================================================ تبيان القرآن

/// The app's own day number: it turns at two in the morning, universal time.
int _arena() => (DateTime.now().toUtc().millisecondsSinceEpoch - 2 * 3600000) ~/ 86400000;

/// The number that stands for a reader with no account, the same one the app shows.
int _readerNo(String id) {
  var h = 0x811c9dc5;
  for (final c in id.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return 10000 + h % 90000;
}

const _os = {'ios': 'آيفون', 'android': 'أندرويد', 'web': 'الموقع', 'macos': 'ماك', 'windows': 'ويندوز'};

FRow _readerRow(Doc d, int today) {
  final h = d['h'] is Map ? d['h'] as Map : const {};
  var streak = 0;
  for (var x = h.containsKey('d$today') ? today : today - 1; h.containsKey('d$x'); x--) {
    streak++;
  }
  final v = _s(d['v']), guest = v.startsWith('@');
  final ver = guest ? v.split(' ').skip(1).join(' ') : v;
  return FRow(
    _s(d['n']).isEmpty ? 'قارئ رقم ${_readerNo(_s(d['id']))}' : _s(d['n']),
    sub: [
      [_os[_s(d['o'])] ?? _s(d['o']), _cut(_s(d['m']), 26), if (ver.isNotEmpty) 'النسخة $ver'].where((x) => x.isNotEmpty).join(' · '),
      ['${_n(d['dy'])} يوم استعمال', if (streak > 1) '$streak متتالية', 'قراءة ${_mins(_n(d['rd']))}', 'استماع ${_mins(_n(d['ls']))}', if (_n(d['ts']) > 0) 'تسميع ${_n(d['ts'])}'].join(' · '),
      if (guest) 'جاء من رابطك',
    ].join('\n'),
    trail: _ago(d['at']),
    hot: guest,
  );
}

List<Feature> _tibyan(Bridge b) {
  final f = b.f;
  return [
    Feature('readers', 'القرّاء', 'من يستعمل التطبيق كل يوم، بحساب أو بلا حساب', 'people', () async {
      final d = _arena();
      final c = await b.counts([
        ('use', [('l', '>', 0)]),
        ('use', [('l', '==', d), ('u', '==', '')]),
        ('use', [('f', '==', d)]),
        ('use', [('f', '>=', d - 6), ('f', '<=', d)]),
        for (var i = 13; i >= 0; i--) ('use', [('h.d${d - i}.r', '>=', 0)]),
      ]);
      final sums = await Future.wait([for (final day in [d, d - 1]) for (final k in ['r', 'l', 't']) f.sum('use', 'h.d$day.$k', where: [('h.d$day.$k', '>=', 0)])]);
      final days = c.sublist(4), today = days.last;
      final list = await f.query('use', where: [('at', '>', 0)], orderBy: 'at', desc: true, limit: 50);
      return FData(
        daysTitle: 'من فتحوا التطبيق كل يوم',
        days: [for (var i = 0; i < 14; i++) DayPoint(_back(13 - i), days[i] ?? 0)],
        groups: [
          StatGroup('القرّاء', [Stat('كل من استعمله', c[0]), Stat('اليوم', today), Stat('أمس', days[12]), Stat('منهم بحساب اليوم', today == null || c[1] == null ? null : (today - c[1]!).clamp(0, today))]),
          StatGroup('الجدد', [Stat('بدأوا اليوم', c[2]), Stat('بدأوا في 7 أيام', c[3])]),
          StatGroup('اليوم', [Stat('دقائق القراءة', sums[0]), Stat('دقائق الاستماع', sums[1]), Stat('مرات التسميع', sums[2])]),
          StatGroup('أمس', [Stat('دقائق القراءة', sums[3]), Stat('دقائق الاستماع', sums[4]), Stat('مرات التسميع', sums[5])]),
        ],
        note: 'كل نسخة من التطبيق تُحسب مرة، وتُعرف بعلامة عشوائية لا بالجوال. يبدأ اليوم 5 فجرًا بتوقيت مكة.',
        sections: [FSection('آخر من فتحه', [for (final x in list) if (x['o'] != 'link') _readerRow(x, d)])],
      );
    }),
    Feature('links', 'روابط الدعوة', 'كم ضُغط كل رابط من روابطك، وكم انضم منه', 'link', () async {
      final named = await f.query('use', where: [('o', '==', 'link')], limit: 60);
      final marks = [('mutawwir', 'رابطك الرئيسي'), for (final x in named) if (_s(x['m']).startsWith('mutawwir')) (_s(x['m']), _s(x['n']))];
      final rows = await Future.wait([
        for (final m in marks)
          () async {
            final r = await Future.wait([f.get('refs/${m.$1}'), f.get('refs/${m.$1}-all')]);
            return (m.$2, _n(r[1]?['o']), _n(r[0]?['o']), _n(r[0]?['j']));
          }()
      ]);
      rows.sort((x, y) => y.$3.compareTo(x.$3));
      int all(int Function((String, int, int, int)) g) => rows.fold(0, (p, e) => p + g(e));
      return FData(groups: [
        StatGroup('كل روابطك', [Stat('ضغطات', all((e) => e.$2)), Stat('أشخاص فتحوها', all((e) => e.$3)), Stat('انضموا', all((e) => e.$4)), Stat('عدد الروابط', rows.length)])
      ], sections: [
        FSection('رابطًا رابطًا', [for (final e in rows) FRow(e.$1.isEmpty ? 'رابط بلا اسم' : e.$1, sub: 'ضغطات ${e.$2} · أشخاص ${e.$3} · انضموا ${e.$4}', trail: '${e.$4}', hot: e.$4 > 0)],
            note: 'إضافة رابط جديد أو تسميته من خانة المطوّر في تبيان القرآن.')
      ]);
    }),
    Feature('umrah', 'مسابقة العمرة', 'من انضم إلى المسابقة، وآخرهم', 'gift', () async {
      final d0 = _back(0).millisecondsSinceEpoch;
      final c = await b.counts([('umrah', []), ('umrah', [('at', '>=', d0)]), ('umrah', [('at', '>=', _back(6).millisecondsSinceEpoch)]), ('umrahFlag', [])]);
      final l = await f.query('umrah', orderBy: 'at', desc: true, limit: 40);
      return FData(groups: [
        StatGroup('المنضمّون', [Stat('الكل', c[0]), Stat('اليوم', c[1]), Stat('في 7 أيام', c[2]), Stat('مشتبه بهم', c[3])])
      ], sections: [
        FSection('آخر من انضم أو غيّر اسمه', [for (final x in l) FRow(_s(x['n']).isEmpty ? 'بلا اسم' : _s(x['n']), sub: [if (_s(x['c']).isNotEmpty) _s(x['c']), if (_n(x['k']) > 0) 'رقمه ${_n(x['k'])}'].join(' · '), trail: _ago(x['at']))])
      ]);
    }),
    Feature('ads', 'إعلان جوجل', 'أرقام إعلانك كما قرأها حسابك في جوجل آخر مرة', 'megaphone', () async {
      final j = await _json('https://tibyan-ads.www774475437.workers.dev/', headers: {'authorization': 'Bearer ${await f.idToken()}'}) as Map;
      final camps = [for (final x in j['list'] as List? ?? const []) if (x is Map) x];
      double n(Object? v) => v is num ? v.toDouble() : 0;
      String money(double v) => v.toStringAsFixed(2);
      final byDay = <String, List<double>>{};
      for (final c in camps) {
        for (final d in c['days'] as List? ?? const []) {
          final a = byDay.putIfAbsent(_s((d as Map)['d']), () => [0, 0, 0, 0]);
          a[0] += n(d['v']);
          a[1] += n(d['c']);
          a[2] += n(d['i']);
          a[3] += n(d['m']);
        }
      }
      final keys = byDay.keys.toList()..sort();
      double t(int i) => byDay.values.fold(0.0, (p, e) => p + e[i]);
      return FData(
        daysTitle: 'التثبيتات من الإعلان كل يوم',
        days: [for (final k in keys) if (DateTime.tryParse(k) != null) DayPoint(DateTime.parse(k), byDay[k]![2])],
        groups: [
          StatGroup('كل الحملات', [Stat('ظهر الإعلان', t(0).round()), Stat('ضغطوا عليه', t(1).round()), Stat('ثبّتوا التطبيق', t(2).round()), Stat('الصرف بالدولار', double.parse(money(t(3))))],
              note: t(2) > 0 ? 'كلفة التثبيت الواحد ${money(t(3) / t(2))} دولار. آخر قراءة ${_ago(j['at'])}.' : 'آخر قراءة ${_ago(j['at'])}.')
        ],
        sections: [
          FSection('الحملات', [
            for (final c in camps)
              FRow(_s(c['name']),
                  sub: 'الحالة: ${_s(c['state']).isEmpty ? _s(c['status']) : _s(c['state'])} · الميزانية اليومية ${money(n(c['budget']))}${_s(c['end']).isEmpty ? '' : ' · تنتهي ${_s(c['end'])}'}',
                  hot: _s(c['status']) != 'PAUSED')
          ])
        ],
      );
    }),
    Feature('errs', 'الأعطال', 'ما تعطّل عند القرّاء، الأحدث أولًا', 'bug', () async {
      final c = await b.counts([('errs', []), ('errs', [('at', '>=', _back(0).millisecondsSinceEpoch)])]);
      final l = await f.query('errs', orderBy: 'at', desc: true, limit: 60);
      return FData(groups: [
        StatGroup('الأعطال', [Stat('أنواعها', c[0]), Stat('ظهر منها اليوم', c[1])])
      ], sections: [
        FSection('الأحدث', [
          for (final x in l)
            FRow(_cut(_s(x['m']), 140),
                sub: ['تكرّر ${_n(x['n']).clamp(1, 1 << 30)} مرة', if (_s(x['v']).isNotEmpty) 'النسخة ${_s(x['v'])}', if (_s(x['d']).isNotEmpty) _cut(_s(x['d']), 30), if (_s(x['w']).isNotEmpty) '\n${_cut(_s(x['w']), 110)}'].join(' · '),
                trail: _ago(x['at']),
                hot: _n(x['n']) >= 5,
                acts: [Act('أُصلح، احذفه من القائمة', () => f.commit([Put.delete('errs/${x['id']}')]))])
        ], note: 'المس عطلًا لتحذفه بعد إصلاحه.')
      ]);
    }),
  ];
}

// ================================================================ القرآن كروما

List<Feature> _chroma(Bridge b) {
  final f = b.f;
  return [
    Feature('newest', 'أحدث المسجّلين', 'آخر من دخل بحسابه', 'people', () async {
      final l = await f.query('users', orderBy: 'at', desc: true, limit: 30);
      return FData(sections: [
        FSection('آخر 30', [
          for (final x in l)
            FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']),
                sub: [if (_n(x['num']) > 0) 'رقمه ${_n(x['num'])}', if (_n(x['seen']) > 0) 'آخر دخول ${_ago(x['seen'])}', if (_s(x['badge']).isNotEmpty) 'شارة: ${_s(x['badge'])}'].join(' · '), trail: _ago(x['at']))
        ])
      ]);
    }),
    Feature('videos', 'المقاطع المنشورة', 'آخر ما نُشر، مع إخفائه أو إظهاره', 'play', () async {
      final c = await b.counts([('videos', []), ('videos', [('hidden', '==', true)]), ('videos', [('hold', '==', 'review')]), ('videos', [('at', '>=', _now - 7 * 86400000)])]);
      final l = await f.query('videos', orderBy: 'at', desc: true, limit: 40);
      return FData(groups: [
        StatGroup('المقاطع', [Stat('الكل', c[0]), Stat('مخفية', c[1]), Stat('محجوزة للمراجعة', c[2]), Stat('نُشرت في 7 أيام', c[3])])
      ], sections: [
        FSection('الأحدث', [
          for (final x in l)
            FRow('المقطع ${_n(x['num'])}${_s(x['author']).isEmpty ? '' : ' · ${_s(x['author'])}'}',
                sub: [if (x['hidden'] == true) 'مخفي', if (x['hold'] == 'review') 'محجوز للمراجعة', if (_n(x['likes']) > 0) 'إعجابات ${_n(x['likes'])}', if (_n(x['views']) > 0) 'مشاهدات ${_n(x['views'])}'].join(' · '),
                trail: _ago(x['at']),
                hot: x['hold'] == 'review',
                acts: [
                  x['hidden'] == true
                      ? Act('أظهره للجميع', () => f.commit([Put('videos/${x['id']}', {'hidden': false}, mustExist: true)]))
                      : Act('أخفه عن الجميع', () => f.commit([Put('videos/${x['id']}', {'hidden': true}, mustExist: true)]), danger: true)
                ])
        ], note: 'المس مقطعًا لتخفيه أو تظهره.')
      ]);
    }),
    Feature('contrib', 'طلبات المساهمة', 'من طلب أن يساهم في توقيت القرّاء', 'hand', () async {
      final l = await f.query('contrib', limit: 60);
      l.sort((x, y) => _n(y['at']).compareTo(_n(x['at'])));
      String st(Object? s) => switch (s) { 'ok' => 'مقبول', 'no' => 'مرفوض', _ => 'ينتظر' };
      return FData(sections: [
        FSection('الطلبات', [for (final x in l) FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']), sub: st(x['state']), trail: _ago(x['at']), hot: x['state'] == 'wait')],
            note: 'القبول والرفض من خانة المطوّر في القرآن كروما.')
      ]);
    }),
  ];
}

// ================================================================ منتقيات الشعر

List<Feature> _muntaqayat(Bridge b) {
  final f = b.f;
  return [
    Feature('orders', 'الطلبات', 'طلبات الاشتراك والخدمات', 'bag', () async {
      final l = await f.query('orders', orderBy: 'at', desc: true, limit: 60);
      return FData(groups: [
        StatGroup('الطلبات', [Stat('المعروض', l.length), Stat('جديدة', l.where((x) => x['status'] == 'جديد').length)])
      ], sections: [
        FSection('الأحدث', [
          for (final x in l)
            FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']),
                sub: [_s(x['status']), if (_s(x['publicId']).isNotEmpty) 'رقمه ${_s(x['publicId'])}', if (_s(x['note']).isNotEmpty) '\n${_cut(_s(x['note']), 160)}'].join(' · '),
                trail: _ago(x['at']),
                hot: x['status'] == 'جديد',
                acts: [
                  if (x['status'] != 'تمّ') Act('علّمه «تمّ»', () => f.commit([Put('orders/${x['id']}', {'status': 'تمّ'}, mustExist: true)])),
                  if (x['status'] != 'جديد') Act('أعده «جديد»', () => f.commit([Put('orders/${x['id']}', {'status': 'جديد'}, mustExist: true)])),
                ])
        ])
      ]);
    }),
    Feature('modlog', 'سجلّ المشرفين', 'ما فعله المشرفون، الأحدث أولًا', 'list', () async {
      final l = await f.query('modlog', orderBy: 'at', desc: true, limit: 80);
      final by = <String, int>{};
      for (final x in l) {
        by[_s(x['name'])] = (by[_s(x['name'])] ?? 0) + 1;
      }
      final top = by.entries.toList()..sort((x, y) => y.value.compareTo(x.value));
      return FData(groups: [
        StatGroup('في آخر ${l.length} عملًا', [for (final e in top.take(4)) Stat(e.key.isEmpty ? 'بلا اسم' : e.key, e.value)])
      ], sections: [
        FSection('الأحدث', [
          for (final x in l)
            FRow('${_s(x['name'])}: ${_s(x['what'])}', sub: [_cut(_s(x['text']), 140), if (x['pend'] == true) 'ينتظر موافقتك', if (x['undone'] != null) 'تراجعتَ عنه'].where((e) => e.isNotEmpty).join(' · '), trail: _ago(x['at']), hot: x['pend'] == true)
        ], note: 'الموافقة والتراجع من سجلّ المشرفين في منتقيات الشعر.')
      ]);
    }),
    Feature('newest', 'أحدث القرّاء', 'آخر من سجّل في التطبيق', 'people', () async {
      final l = await f.query('users', orderBy: 'joined', desc: true, limit: 30);
      return FData(sections: [
        FSection('آخر 30', [
          for (final x in l)
            FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']),
                sub: [if (_s(x['publicId']).isNotEmpty) 'رقمه ${_s(x['publicId'])}', if (_n(x['lastAt']) > 0) 'آخر فتح ${_ago(x['lastAt'])}', if (x['plus'] == true) 'مشترك'].join(' · '), trail: _ago(x['joined']), hot: x['plus'] == true)
        ])
      ]);
    }),
    Feature('pending', 'ما ينتظر المراجعة', 'الإلقاء والخلفيات التي لم تُقبل بعد', 'clock', () async {
      final r = await Future.wait([f.query('voices', where: [('status', '==', 'pending')], limit: 40), f.query('backgrounds', where: [('status', '==', 'pending')], limit: 40)]);
      FRow row(Doc x) => FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']), sub: _cut(_s(x['title']).isEmpty ? _s(x['text']) : _s(x['title']), 120), trail: _ago(x['at']), hot: true);
      return FData(groups: [
        StatGroup('تنتظر', [Stat('إلقاء', r[0].length), Stat('خلفيات', r[1].length)])
      ], sections: [
        if (r[0].isNotEmpty) FSection('إلقاء', [for (final x in r[0]) row(x)]),
        if (r[1].isNotEmpty) FSection('خلفيات', [for (final x in r[1]) row(x)]),
      ], note: 'القبول والرفض من التطبيق نفسه، لأنه يعرض الصوت والصورة.');
    }),
  ];
}

// ================================================================ ابن الشابرة، وسلمان العماد

List<Feature> _sheikh(Bridge b) {
  final f = b.f;
  final raw = 'https://raw.githubusercontent.com/$kOwner/${b.app.repo}/media';
  return [
    Feature('usage', 'ساعات الاستعمال', 'متى يفتحون التطبيق، وكم يقرؤون', 'clock', () async {
      final m = await _json('$raw/usage.json?t=${_now ~/ 600000}') as Map;
      final days = (m['days'] as Map? ?? const {}).entries.toList()..sort((x, y) => '${x.key}'.compareTo('${y.key}'));
      final hours = List<int>.filled(24, 0);
      var mins = 0, people = 0, web = 0;
      for (final e in days.length > 7 ? days.sublist(days.length - 7) : days) {
        final d = e.value as Map;
        for (final (i, x) in (d['hours'] as List? ?? const []).indexed) {
          if (i < 24) hours[i] += _n(x);
        }
        for (final x in (d['minutes'] as Map? ?? const {}).values) {
          mins += _n(x);
        }
        people += _n(d['people']);
        web += _n(d['web']);
      }
      final off = DateTime.now().timeZoneOffset.inHours;
      final local = [for (var i = 0; i < 24; i++) hours[((i - off) % 24 + 24) % 24]];
      var peak = 0;
      for (var i = 1; i < 24; i++) {
        if (local[i] > local[peak]) peak = i;
      }
      String hr(int h) => '${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'ص' : 'م'}';
      return FData(
        daysTitle: 'القرّاء كل يوم',
        days: [for (final e in days) if (DateTime.tryParse('${e.key}') != null) DayPoint(DateTime.parse('${e.key}'), _n((e.value as Map)['people']))],
        groups: [
          StatGroup('آخر 7 أيام', [Stat('زيارات', people), Stat('منها من الموقع', web), Stat('دقائق القراءة', mins), Stat('دقائق لكل زيارة', people == 0 ? null : (mins / people).round())],
              note: 'أكثر ساعة يُفتح فيها التطبيق: ${hr(peak)} بتوقيتك.'),
        ],
        sections: [
          FSection('ساعة بساعة في 7 أيام، بتوقيتك', [for (var i = 0; i < 24; i++) if (local[i] > 0) FRow(hr(i), trail: '${local[i]}', hot: i == peak)])
        ],
      );
    }),
    Feature('top', 'الأكثر قراءة', 'أكثر الأجوبة مشاهدة منذ البداية', 'flame', () async {
      final m = await _json('$raw/views.json?t=${_now ~/ 600000}') as Map;
      final v = (m['v'] as Map? ?? const {}).entries.toList()..sort((x, y) => _n((y.value as List)[0]).compareTo(_n((x.value as List)[0])));
      final top = v.take(20).toList();
      final titles = await Future.wait([
        for (final e in top)
          f.get('answers/${e.key}').then<String>((d) => _s(d?['title']).isEmpty ? _s(d?['question']) : _s(d?['title']), onError: (_) => '')
      ]);
      return FData(sections: [
        FSection('أعلى 20', [
          for (final (i, e) in top.indexed)
            FRow(titles[i].isEmpty ? 'جواب ${e.key}' : _cut(titles[i], 90),
                sub: 'نفعهم ${_n((e.value as List).elementAtOrNull(1))} · لم ينفعهم ${_n((e.value as List).elementAtOrNull(2))}', trail: '${_n((e.value as List)[0])}')
        ], note: 'الرقم عدد المشاهدات. يحدّثه الخادم 4 مرات يوميًا.')
      ]);
    }),
    Feature('misses', 'بحثوا ولم يجدوا', 'كلمات بحث عنها القرّاء بلا نتيجة', 'search', () async {
      final l = await f.query('searchMisses', orderBy: 'count', desc: true, limit: 60);
      return FData(sections: [
        FSection('الأكثر تكرارًا', [for (final x in l) FRow(_s(x['id']), trail: '${_n(x['count'])}', acts: [Act('احذفها من القائمة', () => f.commit([Put.delete('searchMisses/${x['id']}')]))])],
            note: 'كل كلمة هنا موضوع يطلبه القرّاء وليس له جواب في التطبيق. المس كلمة لتحذفها.')
      ]);
    }),
    Feature('log', 'سجلّ الإدارة', 'ما فعله المشرفون والشيخ في التطبيق', 'list', () async {
      final l = await f.query('log', orderBy: 'at', desc: true, limit: 80);
      return FData(sections: [
        FSection('الأحدث', [for (final x in l) FRow(_s(x['action']), sub: [_s(x['by']), _cut(_s(x['target']), 120)].where((e) => e.isNotEmpty).join('\n'), trail: _ago(x['at']))])
      ]);
    }),
  ];
}

// ================================================================ صدى السلفية، وموفق العودي

const _sadaWords = {
  'lessons': 'كل الدروس', 'pub': 'في التطبيق منها', 'series': 'السلاسل', 'sheikhs': 'المشايخ', 'plays': 'تشغيل الدروس', 'opens': 'فتح التطبيق',
  'lives': 'البثوث', 'liveSecs': 'ثواني البث', 'liveSeen': 'حضروا البث', 'livePlays': 'تشغيل تسجيلات البث', 'liveUsers': 'في البث الآن', 'hosts': 'أصحاب البث',
  'follows': 'المتابعات', 'followed': 'مشايخ لهم متابعون', 'questions': 'الأسئلة', 'answered': 'أُجيبت', 'reportsOpen': 'بلاغات مفتوحة', 'reportsClosed': 'بلاغات أُغلقت',
  'verified': 'موثّقون', 'added': 'دروس أضافها المشرفون',
};

List<Feature> _sada(Bridge b) {
  final f = b.f;
  return [
    Feature('server', 'أرقام الخادم', 'المكتبة والبث والمتابعات، من خادم التطبيق', 'server', () async {
      final m = await _json(b.app.api) as Map;
      Stat s(String k) => Stat(_sadaWords[k]!, m[k] as num?);
      List<Stat> have(List<String> ks) => [for (final k in ks) if (m[k] is num) s(k)];
      final wk = [for (final x in m['week'] as List? ?? const []) if (x is List && x.length > 3) x];
      final tops = [for (final x in m['topFollowed'] as List? ?? const []) if (x is List && x.length > 1) x];
      return FData(
        daysTitle: 'تشغيل الدروس كل يوم',
        days: [for (final x in wk) if (DateTime.tryParse('${x[0]}') != null) DayPoint(DateTime.parse('${x[0]}'), _n(x[1]))],
        groups: [
          for (final g in [
            ('المكتبة', ['lessons', 'pub', 'series', 'sheikhs', 'added']),
            ('الاستعمال منذ البداية', ['opens', 'plays', 'follows', 'followed']),
            ('البث', ['lives', 'hosts', 'liveSeen', 'livePlays', 'liveUsers']),
            ('الأسئلة والبلاغات', ['questions', 'answered', 'reportsOpen', 'reportsClosed', 'verified']),
          ])
            if (have(g.$2).isNotEmpty) StatGroup(g.$1, have(g.$2))
        ],
        sections: [
          if (wk.isNotEmpty) FSection('يومًا بيوم', [for (final x in wk.reversed) FRow('${x[0]}', sub: 'تشغيل ${_n(x[1])} · فتح ${_n(x[2])} · بحث ${_n(x[3])}')]),
          if (tops.isNotEmpty) FSection('أكثر المشايخ متابعة', [for (final x in tops) FRow('${x[0]}', trail: '${_n(x[1])}')]),
        ],
      );
    }),
    Feature('stafflog', 'سجلّ المشرفين', 'ما فعله المشرفون، الأحدث أولًا', 'list', () async {
      final l = await f.query('staff_log', orderBy: 'at', desc: true, limit: 80);
      return FData(sections: [
        FSection('الأحدث', [for (final x in l) FRow('${_s(x['n'])}: ${_s(x['a'])}', sub: _cut(_s(x['d']), 160), trail: _ago(x['at']))])
      ]);
    }),
    Feature('staffreq', 'طلبات الإشراف', 'من طلب أن يكون مشرفًا', 'hand', () async {
      final l = await f.query('staff_req', limit: 40);
      return FData(sections: [
        FSection('الطلبات', [
          for (final x in l)
            FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']), sub: _s(x['email']), trail: _ago(x['at']), hot: true, acts: [Act('ارفض الطلب', () => f.commit([Put.delete('staff_req/${x['id']}')]), danger: true)])
        ], note: l.isEmpty ? 'لا طلبات الآن.' : 'القبول من لوحة المطوّر في التطبيق نفسه، لأنه يحدّد صلاحياته. المس طلبًا لترفضه.')
      ]);
    }),
    Feature('newest', 'أحدث المسجّلين', 'آخر من أنشأ حسابًا', 'people', () async {
      final l = await f.query('users', orderBy: 'at', desc: true, limit: 30);
      return FData(sections: [
        FSection('آخر 30', [for (final x in l) FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']), sub: [if (_n(x['no']) > 0) 'رقمه ${_n(x['no'])}', if (_n(x['n']) > 0) 'رقمه ${_n(x['n'])}'].join(' · '), trail: _ago(x['at']))])
      ]);
    }),
  ];
}

// ================================================================ مكتبة العلماء

List<Feature> _library(Bridge b) {
  final f = b.f;
  return [
    Feature('posts', 'أحدث الفوائد', 'آخر ما نشره القرّاء، مع حذف ما لا يصلح', 'quote', () async {
      final l = await f.query('posts', orderBy: 'at', desc: true, limit: 40);
      return FData(sections: [
        FSection('الأحدث', [
          for (final x in l)
            FRow(_cut(_s(x['text']), 150),
                sub: [_s(x['name']), if (_s(x['scholar']).isNotEmpty) _s(x['scholar']), if (_s(x['topic']).isNotEmpty) _s(x['topic']), if (_n(x['likes']) > 0) 'إعجابات ${_n(x['likes'])}'].where((e) => e.isNotEmpty).join(' · '),
                trail: _ago(x['at']),
                acts: [Act('احذف الفائدة', () => f.commit([Put.delete('posts/${x['id']}')]), danger: true, ask: 'تُحذف الفائدة من المكتبة نهائيًا.')])
        ], note: 'المس فائدة لتحذفها.')
      ]);
    }),
    Feature('newest', 'أحدث المسجّلين', 'آخر من أنشأ حسابًا', 'people', () async {
      final l = await f.query('users', orderBy: 'at', desc: true, limit: 30);
      return FData(sections: [
        FSection('آخر 30', [
          for (final x in l)
            FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']),
                sub: [if (_s(x['pid']).isNotEmpty) 'رقمه ${_s(x['pid'])}', if (x['verified'] == true) 'موثّق', if (x['banned'] == true) 'موقوف'].join(' · '),
                trail: _ago(x['at']),
                hot: x['banned'] == true,
                acts: [
                  x['banned'] == true
                      ? Act('ارفع الإيقاف عنه', () => f.commit([Put('users/${x['id']}', {'banned': false}, mustExist: true)]))
                      : Act('أوقفه عن النشر', () => f.commit([Put('users/${x['id']}', {'banned': true}, mustExist: true)]), danger: true, ask: 'لا يستطيع بعدها نشر فائدة ولا مراسلتك حتى ترفع الإيقاف.')
                ])
        ])
      ]);
    }),
  ];
}

// ================================================================ دفتر الحسابات

List<Feature> _ledger(Bridge b) {
  final f = b.f;
  return [
    Feature('newest', 'أحدث المسجّلين', 'آخر من أنشأ حسابًا، واشتراكه', 'people', () async {
      final l = await f.query('users', orderBy: 'at', desc: true, limit: 40);
      String plan(Doc x) => x['grant'] == true ? 'مفتوح مجانًا' : switch (x['plan']) { 'm' => 'مشترك شهريًا', 'y' => 'مشترك سنويًا', 'g' => 'مفتوح مجانًا', _ => x['sub'] == true ? 'مشترك' : 'مجاني' };
      return FData(sections: [
        FSection('آخر 40', [
          for (final x in l)
            FRow(_s(x['name']).isEmpty ? 'بلا اسم' : _s(x['name']),
                sub: ['رقمه ${_n(x['num'])}', plan(x), if (x['lapsed'] == true) 'انتهى اشتراكه'].join(' · '),
                trail: _ago(x['at']),
                hot: x['sub'] == true,
                acts: [
                  x['grant'] == true
                      ? Act('أغلق المجاني عنه', () => f.commit([Put('users/${x['id']}', {'grant': false}, mustExist: true)]), danger: true)
                      : Act('افتح له المجاني', () => f.commit([Put('users/${x['id']}', {'grant': true}, mustExist: true)]), ask: 'يصير الدفتر مفتوحًا له بلا اشتراك.')
                ])
        ], note: 'دفاتر الناس نفسها لا يقرؤها أحد غيرهم، ولا أنت.')
      ]);
    }),
    Feature('usage', 'استهلاك Firebase', 'ما يعدّه خادم التطبيق كل يوم', 'server', () async {
      final m = await f.get('meta/usage') ?? const {};
      final rows = [for (final e in m.entries) if (e.key != 'id') e]..sort((x, y) => x.key.compareTo(y.key));
      String show(Object? v) => v is Map ? v.entries.map((e) => '${e.key}: ${e.value}').join(' · ') : '$v';
      return FData(sections: [
        FSection('كما كتبه الخادم', [for (final e in rows) FRow(e.key, sub: _cut(show(e.value), 200))], note: rows.isEmpty ? 'لم يكتب الخادم شيئًا بعد.' : '')
      ]);
    }),
  ];
}

// ================================================================ الشيخ فيصل الحاشدي

List<Feature> _hashidi(HashidiBridge b) => [
      Feature('staff', 'الشيخ والمشرفون', 'من له صلاحية، ومتى فتح التطبيق آخر مرة', 'shield', () async {
        final m = await b.call('GET', '/staff');
        String role(Object? r) => switch (r) { 'dev' => 'المطوّر', 'sheikh' => 'الشيخ', _ => 'مشرف' };
        return FData(sections: [
          FSection('أصحاب الصلاحية', [
            for (final x in m['list'] as List? ?? const [])
              FRow(_s((x as Map)['name']).isEmpty ? 'رقم ${x['id']}' : _s(x['name']),
                  sub: [role(x['role']), if (_s(x['email']).isNotEmpty) _s(x['email']), if ((x['perms'] as List? ?? const []).isNotEmpty) 'صلاحياته: ${(x['perms'] as List).join('، ')}'].join(' · '), trail: _ago(x['seen']))
          ]),
          if ((m['pending'] as List? ?? const []).isNotEmpty)
            FSection('أُضيفوا ولم يدخلوا بعد', [for (final x in m['pending'] as List) FRow(_s((x as Map)['email']), sub: role(x['role']), trail: _ago(x['at']), hot: true)]),
        ]);
      }),
      Feature('ask', 'إعدادات «اسأل الشيخ»', 'هل الباب مفتوح، وحدّ الأسئلة في اليوم', 'question', () async {
        final c = (await b.call('GET', '/me'))['config'] as Map? ?? const {};
        final open = c['ask'] == true;
        return FData(sections: [
          FSection('الآن', [
            FRow(open ? 'باب الأسئلة مفتوح' : 'باب الأسئلة مغلق',
                sub: 'المس لتغييره',
                hot: open,
                acts: [Act(open ? 'أغلق باب الأسئلة' : 'افتح باب الأسئلة', () => b.call('PUT', '/config', {'ask': !open}), ask: open ? 'لا يستطيع أحد أن يسأل حتى تفتحه.' : 'يظهر «اسأل الشيخ» لكل القرّاء.')]),
            FRow('حدّ الأسئلة للشخص في اليوم', trail: '${_n(c['limit'])}'),
            if (_s(c['word']).isNotEmpty) FRow('كلمة الشيخ لمن يسأل', sub: _s(c['word'])),
            if (_s(c['site']).isNotEmpty) FRow('موقع الشيخ', sub: _s(c['site'])),
          ], note: 'الأسئلة نفسها يراها الشيخ ومن أذن له، لا المطوّر.')
        ]);
      }),
    ];

// ================================================================ ترجمة المسجد

List<Feature> _masjid(MasjidBridge b) => [
      Feature('months', 'شهرًا بشهر', 'البثوث والمتابعون والجمل المترجمة', 'calendar', () async {
        final m = await b.read();
        return FData(sections: [
          FSection('الأشهر', [
            for (final x in m['months'] as List? ?? const [])
              FRow('${(x as Map)['month']}', sub: 'بثوث ${_n(x['rooms'])} · متابعون ${_n(x['watch'])} · أعلى حضور ${_n(x['peak'])} · جمل ${_n(x['segs'])}', trail: '${_n(x['watch'])}', hot: x['month'] == m['now'])
          ], note: 'حدّ الشهر ${_n(m['limit'])} متابع.')
        ]);
      }),
    ];
