import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../generated/fb_config.g.dart';
import '../services/fb_config.dart';
import '../services/fire.dart';
import '../services/google.dart';
import 'apps.dart';
import 'bridges.dart';
import 'models.dart';

/// Everything the screens show, for all the apps together.
class Hub extends ChangeNotifier {
  Hub._();
  static final Hub I = Hub._();

  static const _keys = FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device));
  late SharedPreferences _p;

  final Map<String, Bridge> bridges = {};
  final Map<String, List<Thread>> _threads = {};
  final Map<String, List<Report>> _reports = {};
  final Map<String, String> errors = {}; // letters that could not be read
  final Map<String, AppStats> stats = {};
  final Map<String, Outside> outside = {};
  final Map<String, bool?> health = {}; // null: being checked
  List<AppDef> _custom = [];
  Set<String> hidden = {}, removed = {};
  bool started = false, loading = false, statsBusy = false;
  int lettersAt = 0;

  int get _now => DateTime.now().millisecondsSinceEpoch;

  // ------------------------------------------------------------ the apps

  List<AppDef> get all => [for (final a in kApps) if (!removed.contains(a.id)) a, ..._custom];
  List<AppDef> get shown => [for (final a in all) if (!hidden.contains(a.id)) a];
  List<AppDef> get gone => [for (final a in kApps) if (removed.contains(a.id)) a];
  AppDef app(String id) => [...kApps, ..._custom].firstWhere((a) => a.id == id);
  bool linkable(String id) => bridges.containsKey(id);
  bool linked(String id) => bridges[id]?.f.signedIn ?? false;
  List<AppDef> get canLink => [for (final a in all) if (linkable(a.id)) a];
  int get linkedCount => canLink.where((a) => linked(a.id)).length;

  Future<void> start() async {
    _p = await SharedPreferences.getInstance();
    hidden = {...?_p.getStringList('hidden')};
    removed = {...?_p.getStringList('removed')};
    try {
      _custom = [for (final x in jsonDecode(_p.getString('custom') ?? '[]') as List) AppDef.fromJson(x as Map)];
    } catch (_) {}
    for (final a in kApps) {
      final b = Bridge.of(a, Fire(kFb[a.id] ?? const FbConfig(key: '', project: '')));
      if (b == null) continue;
      bridges[a.id] = b;
      b.f.onSignedOut = () => _forget(a.id);
      try {
        final s = await _keys.read(key: 'fb_${a.id}');
        if (s != null) {
          final m = jsonDecode(s) as Map;
          b.f.restore('${m['uid']}', '${m['email']}', '${m['refresh']}');
          b.secret = '${m['x'] ?? ''}';
        }
      } catch (_) {}
    }
    for (final a in [...kApps, ..._custom]) {
      try {
        final s = _p.getString('st4_${a.id}'), o = _p.getString('out_${a.id}');
        if (s != null) stats[a.id] = AppStats.fromJson(jsonDecode(s) as Map);
        if (o != null) outside[a.id] = Outside.fromJson(jsonDecode(o) as Map);
      } catch (_) {}
    }
    _loadDesk();
    started = true;
    notifyListeners();
    unawaited(refresh());
  }

  void _keepLists() {
    _p.setStringList('hidden', hidden.toList());
    _p.setStringList('removed', removed.toList());
    _p.setString('custom', jsonEncode([for (final a in _custom) a.toJson()]));
    notifyListeners();
  }

  void hide(String id, bool on) {
    on ? hidden.add(id) : hidden.remove(id);
    _keepLists();
  }

  /// Takes an app off the panel only: the app itself, its people and its code are not touched.
  void remove(AppDef a) {
    hidden.remove(a.id);
    a.custom ? _custom.removeWhere((x) => x.id == a.id) : removed.add(a.id);
    _keepLists();
  }

  void bringBack(String id) {
    removed.remove(id);
    _keepLists();
  }

  void add(String name, String repo, String bundle, String site) {
    final a = AppDef('c${_now.toRadixString(36)}', name, repo, bundle: bundle, site: site, custom: true);
    _custom.add(a);
    _keepLists();
    unawaited(_outsideOf(a, force: true));
  }

  // ------------------------------------------------------------ linking

  /// Opens Google's page for one app. Returns null when linked, else why not (empty: he closed it).
  Future<String?> link(String id) async {
    final b = bridges[id]!;
    try {
      await b.f.signInGoogle(await Google.idToken(id, b.f.c));
      if (b.f.email.toLowerCase() != kDevEmail) {
        final e = b.f.email;
        b.f.signOut();
        notifyListeners();
        return 'دخلت بحساب $e، وهذا التطبيق لا يعرف مطوّرًا غير $kDevEmail.';
      }
      await _keys.write(key: 'fb_$id', value: jsonEncode({'uid': b.f.uid, 'email': b.f.email, 'refresh': b.f.refresh}));
      notifyListeners();
      unawaited(_lettersOf(id));
      unawaited(_statsOf(b.app));
      return null;
    } on Cancelled {
      return '';
    } on FireError catch (e) {
      return e.ar;
    } catch (e) {
      return 'تعذّر الدخول إلى ${b.app.name}: $e';
    }
  }

  /// The apps that do not enter by Google: an e-mail and its password, or the developer's code, typed by him.
  Future<String?> linkWith(String id, {String mail = '', String password = '', String code = ''}) async {
    final b = bridges[id]!;
    try {
      if (b.linkKind == 'code') {
        b.secret = code.trim();
        b.f.restore('dev', kDevEmail, 'code');
      } else {
        await b.f.signInPassword(mail, password);
      }
      final e = await b.afterSignIn();
      if (e != null) {
        b.f.signOut();
        b.secret = '';
        notifyListeners();
        return e;
      }
      await _keys.write(key: 'fb_$id', value: jsonEncode({'uid': b.f.uid, 'email': b.f.email, 'refresh': b.f.refresh, 'x': b.secret}));
      notifyListeners();
      unawaited(_statsOf(b.app));
      return null;
    } on FireError catch (e) {
      b.f.signOut();
      return e.ar;
    } catch (_) {
      b.f.signOut();
      return 'تعذّر الربط.';
    }
  }

  /// Runs one action of a feature. Null when done, else why not.
  Future<String?> run(Act a) => _try(a.run);

  Future<void> _forget(String id) async {
    _threads.remove(id);
    _reports.remove(id);
    errors.remove(id);
    await _keys.delete(key: 'fb_$id');
    notifyListeners();
  }

  Future<void> unlink(String id) async {
    await bridges[id]?.beforeSignOut();
    bridges[id]?.f.signOut();
    await _forget(id);
  }

  // ------------------------------------------------------------ reading

  Future<void> refresh({bool force = false}) async {
    if (loading) return;
    loading = true;
    notifyListeners();
    await Future.wait([for (final a in shown) if (linked(a.id)) _lettersOf(a.id)]);
    lettersAt = _now;
    loading = false;
    notifyListeners();
    await refreshStats(force: force);
  }

  /// When he comes back to the panel: only what has grown old is read again.
  void back() {
    if (started && _now - lettersAt > 180000) refresh();
  }

  Future<void> refreshStats({bool force = false}) async {
    if (statsBusy) return;
    statsBusy = true;
    notifyListeners();
    await Future.wait([
      for (final a in shown)
        if (force || _now - (stats[a.id]?.at ?? 0) > 1800000) _statsOf(a),
      for (final a in shown) _outsideOf(a, force: force),
    ]);
    statsBusy = false;
    notifyListeners();
  }

  Future<void> _lettersOf(String id) async {
    final b = bridges[id]!;
    try {
      final r = await Future.wait([b.threads(), b.reports()]);
      _threads[id] = r[0] as List<Thread>;
      _reports[id] = r[1] as List<Report>;
      errors.remove(id);
    } on FireError catch (e) {
      errors[id] = e.ar;
    } catch (e) {
      errors[id] = 'وصلت الرسائل بصيغة لم أفهمها.';
      debugPrint('letters $id: $e');
    }
    notifyListeners();
  }

  Future<void> _statsOf(AppDef a) async {
    final b = bridges[a.id];
    if (b == null) return;
    AppStats? s;
    var err = '';
    try {
      s = linked(a.id) ? await b.stats() : await b.openStats();
    } on FireError catch (e) {
      err = e.ar;
    } catch (e) {
      err = 'تعذّرت قراءة الأرقام.';
      debugPrint('stats ${a.id}: $e');
    }
    if (s != null) {
      stats[a.id] = s;
      if (s.users != null) {
        final h = _hist[a.id] ??= {};
        h[_dayKey(DateTime.now())] = s.users!;
        while (h.length > 60) {
          h.remove(h.keys.first);
        }
        _p.setString('hist', jsonEncode(_hist));
      }
      _p.setString('st4_${a.id}', jsonEncode(s.toJson()));
    } else if (err.isNotEmpty) {
      final o = stats[a.id];
      stats[a.id] = AppStats(
          groups: o?.groups ?? const [], days: o?.days ?? const [], daysTitle: o?.daysTitle ?? '', users: o?.users, newWeek: o?.newWeek, activeDay: o?.activeDay, activeWeek: o?.activeWeek, at: o?.at ?? 0, error: err);
    }
    notifyListeners();
  }

  /// GitHub answers sixty questions an hour from one phone, so these are asked every six hours.
  Future<void> _outsideOf(AppDef a, {bool force = false}) async {
    final o = outside[a.id];
    if (o != null && _now - o.at < (force ? 1200000 : 21600000)) return;
    int? dl = o?.downloads;
    var tag = o?.tag ?? '', store = o?.store ?? '', url = o?.storeUrl ?? '', build = o?.build ?? '';
    bool? ok = o?.buildOk;
    var bAt = o?.buildAt ?? 0, any = false;
    Future<Object?> ask(String u) async {
      final r = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) throw http.ClientException('${r.statusCode}');
      return jsonDecode(utf8.decode(r.bodyBytes));
    }

    await Future.wait([
      if (a.repo.isNotEmpty)
        ask('https://api.github.com/repos/$kOwner/${a.repo}/releases?per_page=100').then((j) {
          final l = j as List;
          var n = 0, apk = false;
          for (final r in l) {
            for (final f in (r as Map)['assets'] as List) {
              if ('${(f as Map)['name']}'.toLowerCase().endsWith('.apk')) {
                apk = true;
                n += (f['download_count'] as num).toInt();
              }
            }
          }
          dl = apk ? n : null;
          tag = l.isEmpty ? '' : '${(l.first as Map)['tag_name']}';
          any = true;
        }).then((_) {}, onError: (_) {}),
      if (a.repo.isNotEmpty)
        ask('https://api.github.com/repos/$kOwner/${a.repo}/actions/runs?per_page=1').then((j) {
          final l = (j as Map)['workflow_runs'] as List;
          if (l.isNotEmpty) {
            final r = l.first as Map;
            build = '${r['name']}';
            ok = r['status'] == 'completed' ? (r['conclusion'] == 'success' || r['conclusion'] == 'skipped') : null;
            bAt = DateTime.parse('${r['updated_at']}').millisecondsSinceEpoch;
          }
          any = true;
        }).then((_) {}, onError: (_) {}),
      if (a.bundle.isNotEmpty)
        ask('https://itunes.apple.com/lookup?bundleId=${a.bundle}&country=us').then((j) {
          final l = (j as Map)['results'] as List;
          store = l.isEmpty ? '' : '${(l.first as Map)['version']}';
          url = l.isEmpty ? '' : '${(l.first as Map)['trackViewUrl']}'.split('?').first;
          any = true;
        }).then((_) {}, onError: (_) {}),
    ]);
    if (!any) return;
    final n = Outside(downloads: dl, tag: tag, store: store, storeUrl: url, build: build, buildOk: ok, buildAt: bAt, at: _now);
    outside[a.id] = n;
    _p.setString('out_${a.id}', jsonEncode(n.toJson()));
    notifyListeners();
  }

  /// Knocks on every door: sites, servers, databases.
  static const _doors = <(String, String, String)>[
    ('chroma', 'موقع القرآن كروما', 'https://chromaquran.com'),
    ('muntaqayat', 'موقع منتقيات الشعر', 'https://muntaqayat.com'),
    ('ibnshabira', 'موقع ابن الشابرة', 'https://ibnalshabira.com'),
    ('salman', 'موقع سلمان العماد', 'https://$kOwner.github.io/alemad/'),
    ('sada', 'خادم صدى السلفية', 'https://sada-bot.www774475437.workers.dev/app/stats'),
    ('alaudi', 'خادم موفق العودي', 'https://muwaffaq-transfer.www774475437.workers.dev/app/stats'),
    ('alhashidi', 'خادم الشيخ فيصل', 'https://alhashidi-books.www774475437.workers.dev/api/config'),
    ('alhashidi', 'موقع الشيخ فيصل', 'https://faisalalhashidi.com'),
    ('masjid', 'خادم ترجمة المسجد', 'https://masjid-translate-api.www774475437.workers.dev/health'),
  ];
  List<(String, String, String)> get doors => [
        for (final d in _doors) if (all.any((a) => a.id == d.$1)) d,
        for (final a in all) if (a.custom && a.site.startsWith('https://')) (a.id, 'موقع ${a.name}', a.site),
        for (final a in all) if (bridges[a.id]?.usesFire ?? false) (a.id, 'قاعدة بيانات ${a.name}', 'fb:${a.id}'),
      ];

  Future<void> check() async {
    for (final d in doors) {
      health[d.$3] = null;
    }
    notifyListeners();
    await Future.wait([
      for (final d in doors)
        () async {
          var ok = false;
          try {
            if (d.$3.startsWith('fb:')) {
              // an answer of any kind but silence means the database is up
              try {
                await bridges[d.$1]!.f.get('meta/counter');
                ok = true;
              } on FireError catch (e) {
                ok = e.refused || e.status == 'NOT_FOUND';
              }
            } else {
              ok = (await http.get(Uri.parse(d.$3)).timeout(const Duration(seconds: 20))).statusCode == 200;
            }
          } catch (_) {}
          health[d.$3] = ok;
          notifyListeners();
        }()
    ]);
  }

  // ------------------------------------------------------------ what the screens ask for

  List<Thread> get threads => [for (final a in shown) ...?_threads[a.id]]..sort((a, b) {
      final p = (pins.contains(b.id) ? 1 : 0) - (pins.contains(a.id) ? 1 : 0);
      return p != 0 ? p : b.at.compareTo(a.at);
    });
  List<Report> get reports => [for (final a in shown) ...?_reports[a.id]]..sort((a, b) => b.at.compareTo(a.at));
  List<Thread> threadsOf(String id) => _threads[id] ?? const [];
  List<Report> reportsOf(String id) => _reports[id] ?? const [];

  /// Those who wait for the developer himself (the sheikhs' questions are counted apart).
  List<Thread> get waiting => [for (final t in threads) if (waits(t) && !t.forSheikh) t];
  int waitingOf(String id) => threadsOf(id).where((t) => waits(t) && !t.forSheikh).length + reportsOf(id).length;

  int? sum(int? Function(AppStats) f) {
    int? n;
    for (final a in shown) {
      final v = stats[a.id] == null ? null : f(stats[a.id]!);
      if (v != null) n = (n ?? 0) + v;
    }
    return n;
  }

  int? get downloads {
    int? n;
    for (final a in shown) {
      final v = outside[a.id]?.downloads;
      if (v != null) n = (n ?? 0) + v;
    }
    return n;
  }

  /// Apps whose chart counts people opening them (the others chart new members).
  static const opensChart = {'tibyan', 'chroma', 'ibnshabira', 'salman'};

  /// The last [n] days, those apps added together.
  List<DayPoint> opens([int n = 14]) {
    final t = DateTime.now(), sums = <DateTime, num>{};
    for (final a in shown) {
      if (!opensChart.contains(a.id)) continue;
      for (final x in stats[a.id]?.days ?? const <DayPoint>[]) {
        final d = DateTime(x.day.year, x.day.month, x.day.day);
        sums[d] = (sums[d] ?? 0) + x.v;
      }
    }
    return [
      for (var i = n - 1; i >= 0; i--)
        () {
          final d = DateTime(t.year, t.month, t.day - i);
          return DayPoint(d, sums[d] ?? 0);
        }()
    ];
  }

  /// The [n] whole days before today against the [n] before them, in percent; null when there is nothing to compare.
  static int? change(List<DayPoint> d, int n) {
    if (d.length < 2 * n + 1) return null;
    num s(int from) => d.sublist(from, from + n).fold<num>(0, (a, b) => a + b.v);
    final now = s(d.length - 1 - n), old = s(d.length - 1 - 2 * n);
    return old == 0 ? null : ((now - old) * 100 / old).round();
  }

  // ------------------------------------------------------------ his own desk (kept on this phone)

  Set<String> pins = {}, follow = {};
  Map<String, int> done = {}; // closed without an answer, by the time of the last word
  Map<String, String> drafts = {}, notes = {};
  List<String> ready = [];
  Map<String, int> sent = {}; // how many answers he sent from here each day
  Map<String, Map<String, int>> _hist = {}; // how many members each app had each day

  static const _firstReady = [
    'وعليكم السلام ورحمة الله وبركاته. وصلت رسالتك، وسأنظر فيها بإذن الله.',
    'جزاك الله خيرًا على التنبيه. سيُصحَّح في التحديث القادم بإذن الله.',
    'بارك الله فيك. اقتراحك نافع، وقد سجّلته.',
    'أرسل لي صورة من الشاشة حتى أعرف المشكلة.',
  ];

  static String _dayKey(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

  void _loadDesk() {
    try {
      final m = jsonDecode(_p.getString('desk') ?? '{}') as Map;
      pins = {for (final x in m['pins'] as List? ?? const []) '$x'};
      follow = {for (final x in m['follow'] as List? ?? const []) '$x'};
      done = {for (final e in (m['done'] as Map? ?? const {}).entries) '${e.key}': e.value as int};
      drafts = {for (final e in (m['drafts'] as Map? ?? const {}).entries) '${e.key}': '${e.value}'};
      notes = {for (final e in (m['notes'] as Map? ?? const {}).entries) '${e.key}': '${e.value}'};
      sent = {for (final e in (m['sent'] as Map? ?? const {}).entries) '${e.key}': e.value as int};
      ready = [for (final x in m['ready'] as List? ?? _firstReady) '$x'];
      _hist = {
        for (final e in (jsonDecode(_p.getString('hist') ?? '{}') as Map).entries) '${e.key}': {for (final x in (e.value as Map).entries) '${x.key}': x.value as int}
      };
    } catch (_) {
      ready = [..._firstReady];
    }
  }

  void _keepDesk() {
    _p.setString('desk', jsonEncode({'pins': [...pins], 'follow': [...follow], 'done': done, 'drafts': drafts, 'notes': notes, 'sent': sent, 'ready': ready}));
    notifyListeners();
  }

  /// Waits for him: the person wrote last, and he did not close the conversation after that word.
  bool waits(Thread t) => t.waiting && (done[t.id] ?? 0) < t.at;
  bool closed(Thread t) => t.waiting && (done[t.id] ?? 0) >= t.at;

  void pin(Thread t) {
    pins.contains(t.id) ? pins.remove(t.id) : pins.add(t.id);
    _keepDesk();
  }

  void toFollow(Thread t) {
    follow.contains(t.id) ? follow.remove(t.id) : follow.add(t.id);
    _keepDesk();
  }

  void finish(Thread t, bool on) {
    on ? done[t.id] = t.at : done.remove(t.id);
    _keepDesk();
  }

  void draft(Thread t, String x) {
    x.trim().isEmpty ? drafts.remove(t.id) : drafts[t.id] = x;
    _keepDesk();
  }

  void note(Thread t, String x) {
    x.trim().isEmpty ? notes.remove(t.id) : notes[t.id] = x.trim();
    _keepDesk();
  }

  void setReady(List<String> l) {
    ready = l;
    _keepDesk();
  }

  int get sentToday => sent[_dayKey(DateTime.now())] ?? 0;
  int get sentWeek {
    final n = DateTime.now();
    return [for (var i = 0; i < 7; i++) sent[_dayKey(DateTime(n.year, n.month, n.day - i))] ?? 0].fold(0, (a, b) => a + b);
  }

  /// The same conversation as it stands after the last reading.
  Thread? freshOf(Thread t) => threadsOf(t.app).where((x) => x.key == t.key).firstOrNull;

  /// How many members an app gained since the last day it was read, and that day.
  (int, String)? grew(String id) {
    final h = _hist[id];
    if (h == null) return null;
    final today = _dayKey(DateTime.now()), old = [for (final k in h.keys) if (k.compareTo(today) < 0) k]..sort();
    if (old.isEmpty || h[today] == null) return null;
    return (h[today]! - h[old.last]!, old.last);
  }

  // ------------------------------------------------------------ acting

  Future<String?> _try(Future<void> Function() f) async {
    try {
      await f();
      return null;
    } on FireError catch (e) {
      return e.ar;
    } catch (_) {
      return 'تعذّر الإتمام.';
    }
  }

  Future<String?> reply(Thread t, String text) async {
    final e = await _try(() => bridges[t.app]!.reply(t, text));
    if (e == null) {
      drafts.remove(t.id);
      final d = _dayKey(DateTime.now());
      sent[d] = (sent[d] ?? 0) + 1;
      done.remove(t.id);
      _keepDesk();
      await _lettersOf(t.app);
    }
    return e;
  }

  Future<String?> act(String app, Act a) async {
    final e = await _try(a.run);
    if (e == null) await _lettersOf(app);
    return e;
  }

  Future<String?> notice(String app, String text) => _try(() => bridges[app]!.setNotice(text));

  /// For looking at the screens here with made-up letters; the app itself never calls it.
  @visibleForTesting
  void preview(Map<String, List<Thread>> t, Map<String, List<Report>> r) {
    _threads.addAll(t);
    _reports.addAll(r);
    notifyListeners();
  }
}
