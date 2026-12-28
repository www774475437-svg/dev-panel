import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'fb_config.dart';

typedef Doc = Map<String, dynamic>;

/// What went wrong, in words he can act on.
class FireError implements Exception {
  final String status, message;
  const FireError(this.status, this.message);
  bool get signedOut => status == 'UNAUTHENTICATED';
  bool get refused => status == 'PERMISSION_DENIED';
  String get ar => switch (status) {
        'PERMISSION_DENIED' => 'قواعد هذا التطبيق لا تسمح بهذه القراءة أو الكتابة.',
        'UNAUTHENTICATED' => 'انتهى الدخول إلى هذا التطبيق. اربطه من جديد.',
        'NOT_FOUND' => 'غير موجود.',
        'RESOURCE_EXHAUSTED' => 'بلغ التطبيق حدّ Firebase المجاني لهذا اليوم.',
        'NETWORK' => 'لا يوجد اتصال بالإنترنت.',
        'INVALID_LOGIN_CREDENTIALS' || 'INVALID_PASSWORD' || 'EMAIL_NOT_FOUND' => 'البريد أو كلمة المرور غير صحيحة.',
        'FORBIDDEN' => 'الرمز غير صحيح.',
        'FAILED_PRECONDITION' => 'يحتاج هذا الطلب إلى فهرس في Firebase.',
        _ => 'تعذّر الطلب ($status).',
      };
  @override
  String toString() => 'FireError($status, $message)';
}

/// Values the server fills in itself.
class ServerTime {
  const ServerTime();
}

class Inc {
  final int by;
  const Inc(this.by);
}

class AddTo {
  final List<Object?> items;
  const AddTo(this.items);
}

class Remove {
  const Remove();
}

/// One write inside a batch.
class Put {
  final String path;
  final Doc? data; // null: delete
  final bool merge, mustExist;
  const Put(this.path, Doc this.data, {this.merge = true, this.mustExist = false});
  const Put.delete(this.path)
      : data = null,
        merge = true,
        mustExist = false;
}

/// One condition: (field, op, value). op: == > >= < <=
typedef Cond = (String, String, Object?);

/// Firestore and Firebase sign-in over plain https, one of these for each app.
class Fire {
  final FbConfig c;
  final http.Client _h;
  final String _fs, _id, _st;
  Fire(this.c, {http.Client? client, String? emulator, String? authEmulator})
      : _h = client ?? http.Client(),
        _fs = emulator == null ? 'https://firestore.googleapis.com/v1' : 'http://$emulator/v1',
        _id = authEmulator == null ? 'https://identitytoolkit.googleapis.com/v1' : 'http://$authEmulator/identitytoolkit.googleapis.com/v1',
        _st = authEmulator == null ? 'https://securetoken.googleapis.com/v1' : 'http://$authEmulator/securetoken.googleapis.com/v1';

  String uid = '', email = '', refresh = '';
  String _tok = '';
  DateTime _exp = DateTime(2000);
  bool get signedIn => refresh.isNotEmpty;

  /// Called when Google says the sign-in is no longer good.
  void Function()? onSignedOut;

  Future<http.Response> _go(Future<http.Response> Function() f) async {
    try {
      return await f().timeout(const Duration(seconds: 25));
    } on FireError {
      rethrow;
    } catch (_) {
      throw const FireError('NETWORK', '');
    }
  }

  Object? _json(http.Response r) {
    Object? j;
    try {
      j = jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {}
    if (r.statusCode == 200) return j;
    final m = j is List && j.isNotEmpty ? j.first : j;
    final e = m is Map ? m['error'] : null;
    throw FireError(e is Map ? '${e['status'] ?? e['message'] ?? r.statusCode}' : '${r.statusCode}', e is Map ? '${e['message']}' : '');
  }

  // ------------------------------------------------------------ sign-in

  Future<void> signInGoogle(String idToken) async {
    final r = _json(await _go(() => _h.post(Uri.parse('$_id/accounts:signInWithIdp?key=${c.key}'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          'postBody': 'id_token=${Uri.encodeQueryComponent(idToken)}&providerId=google.com',
          'requestUri': 'http://localhost',
          'returnSecureToken': true,
          'returnIdpCredential': true,
        })))) as Map;
    uid = '${r['localId']}';
    email = '${r['email'] ?? ''}';
    refresh = '${r['refreshToken']}';
    _tok = '${r['idToken']}';
    _exp = DateTime.now().add(const Duration(minutes: 50));
  }

  /// E-mail and password, typed by him: they go to Google's sign-in service and nowhere else.
  Future<void> signInPassword(String mail, String password) async {
    final r = _json(await _go(() => _h.post(Uri.parse('$_id/accounts:signInWithPassword?key=${c.key}'),
        headers: {'content-type': 'application/json'}, body: jsonEncode({'email': mail.trim(), 'password': password, 'returnSecureToken': true})))) as Map;
    uid = '${r['localId']}';
    email = '${r['email'] ?? ''}';
    refresh = '${r['refreshToken']}';
    _tok = '${r['idToken']}';
    _exp = DateTime.now().add(const Duration(minutes: 50));
  }

  /// The proof of who he is in this app, for the app's own servers that ask for it.
  Future<String> idToken() => _token();

  void restore(String uid, String email, String refresh) {
    this.uid = uid;
    this.email = email;
    this.refresh = refresh;
  }

  void signOut() {
    uid = email = refresh = _tok = '';
    _exp = DateTime(2000);
  }

  Future<String>? _busy;
  Future<String> _token() {
    if (refresh.isEmpty) return Future.value('');
    if (_tok.isNotEmpty && DateTime.now().isBefore(_exp)) return Future.value(_tok);
    return _busy ??= _renew().whenComplete(() => _busy = null);
  }

  Future<String> _renew() async {
    final r = await _go(() => _h.post(Uri.parse('$_st/token?key=${c.key}'),
        headers: {'content-type': 'application/x-www-form-urlencoded'}, body: 'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(refresh)}'));
    if (r.statusCode == 400 || r.statusCode == 401 || r.statusCode == 403) {
      signOut();
      onSignedOut?.call();
      throw const FireError('UNAUTHENTICATED', 'refresh refused');
    }
    final m = _json(r) as Map;
    _tok = '${m['id_token']}';
    refresh = '${m['refresh_token']}';
    _exp = DateTime.now().add(const Duration(minutes: 50));
    return _tok;
  }

  Future<Map<String, String>> _head() async {
    final t = await _token();
    return {'content-type': 'application/json', if (t.isNotEmpty) 'authorization': 'Bearer $t'};
  }

  // ------------------------------------------------------------ reading

  String get _root => 'projects/${c.project}/databases/(default)/documents';

  Uri _url(String tail) => Uri.parse('$_fs/$_root$tail${tail.contains('?') ? '&' : '?'}key=${c.key}');
  static String _enc(String path) => path.split('/').map(Uri.encodeComponent).join('/');

  /// The document, with its id under «id», or null.
  Future<Doc?> get(String path) async {
    final h = await _head();
    final r = await _go(() => _h.get(_url('/${_enc(path)}'), headers: h));
    if (r.statusCode == 404) return null;
    return _doc(_json(r) as Map);
  }

  static Doc _doc(Map d) => {..._fields(d['fields'] as Map? ?? const {}), 'id': '${d['name']}'.split('/').last};

  Doc _structured(String col, List<Cond> where, String? orderBy, bool desc, int? limit) {
    final parts = col.split('/');
    Doc f(Cond w) => {
          'fieldFilter': {
            'field': {'fieldPath': w.$1},
            'op': const {'==': 'EQUAL', '>': 'GREATER_THAN', '>=': 'GREATER_THAN_OR_EQUAL', '<': 'LESS_THAN', '<=': 'LESS_THAN_OR_EQUAL'}[w.$2],
            'value': encode(w.$3),
          }
        };
    return {
      'from': [
        {'collectionId': parts.last}
      ],
      if (where.length == 1) 'where': f(where.first),
      if (where.length > 1)
        'where': {
          'compositeFilter': {'op': 'AND', 'filters': [for (final w in where) f(w)]}
        },
      if (orderBy != null)
        'orderBy': [
          {'field': {'fieldPath': orderBy}, 'direction': desc ? 'DESCENDING' : 'ASCENDING'}
        ],
      if (limit != null) 'limit': limit,
    };
  }

  String _parent(String col) {
    final p = col.split('/')..removeLast();
    return p.isEmpty ? '' : '/${_enc(p.join('/'))}';
  }

  Future<List<Doc>> query(String col, {List<Cond> where = const [], String? orderBy, bool desc = false, int? limit}) async {
    final h = await _head();
    final r = _json(await _go(() => _h.post(_url('${_parent(col)}:runQuery'),
        headers: h, body: jsonEncode({'structuredQuery': _structured(col, where, orderBy, desc, limit)})))) as List;
    return [for (final x in r) if ((x as Map)['document'] != null) _doc(x['document'] as Map)];
  }

  /// How many documents, counted on the server (a read for each thousand, not one each).
  Future<int> count(String col, {List<Cond> where = const []}) async {
    final h = await _head();
    final r = _json(await _go(() => _h.post(_url('${_parent(col)}:runAggregationQuery'),
        headers: h,
        body: jsonEncode({
          'structuredAggregationQuery': {
            'structuredQuery': _structured(col, where, null, false, null),
            'aggregations': [
              {'alias': 'n', 'count': <String, dynamic>{}}
            ]
          }
        })))) as List;
    final v = (((r.first as Map)['result'] as Map)['aggregateFields'] as Map)['n'] as Map;
    return int.parse('${v['integerValue'] ?? 0}');
  }

  /// The sum of one number over the documents, added up on the server. Null when it could not be read.
  Future<num?> sum(String col, String field, {List<Cond> where = const []}) async {
    try {
      final h = await _head();
      final r = _json(await _go(() => _h.post(_url('${_parent(col)}:runAggregationQuery'),
          headers: h,
          body: jsonEncode({
            'structuredAggregationQuery': {
              'structuredQuery': _structured(col, where, null, false, null),
              'aggregations': [
                {'alias': 's', 'sum': {'field': {'fieldPath': field}}}
              ]
            }
          })))) as List;
      final v = (((r.first as Map)['result'] as Map)['aggregateFields'] as Map)['s'] as Map;
      return v['integerValue'] != null ? int.parse('${v['integerValue']}') : (v['doubleValue'] as num?) ?? 0;
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------------ writing

  static final _rnd = Random.secure();
  static String newId() {
    const a = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(20, (_) => a[_rnd.nextInt(a.length)]).join();
  }

  /// All the writes happen together, or none of them.
  Future<void> commit(List<Put> puts) async {
    final h = await _head();
    final writes = [
      for (final p in puts)
        if (p.data == null) {'delete': '$_root/${p.path}'} else _write(p)
    ];
    _json(await _go(() => _h.post(_url(':commit'), headers: h, body: jsonEncode({'writes': writes}))));
  }

  Doc _write(Put p) {
    final fields = <String, dynamic>{}, mask = <String>[], tr = <Doc>[];
    String q(String k) => RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(k) ? k : '`${k.replaceAll('`', r'\`')}`';
    p.data!.forEach((k, v) {
      if (v is ServerTime) {
        tr.add({'fieldPath': q(k), 'setToServerValue': 'REQUEST_TIME'});
      } else if (v is Inc) {
        tr.add({'fieldPath': q(k), 'increment': {'integerValue': '${v.by}'}});
      } else if (v is AddTo) {
        tr.add({'fieldPath': q(k), 'appendMissingElements': {'values': [for (final x in v.items) encode(x)]}});
      } else {
        mask.add(q(k));
        if (v is! Remove) fields[k] = encode(v);
      }
    });
    return {
      'update': {'name': '$_root/${p.path}', 'fields': fields},
      if (p.merge) 'updateMask': {'fieldPaths': mask},
      if (tr.isNotEmpty) 'updateTransforms': tr,
      if (p.mustExist) 'currentDocument': {'exists': true},
    };
  }

  // ------------------------------------------------------------ values

  static Doc encode(Object? v) => switch (v) {
        null => {'nullValue': null},
        final bool b => {'booleanValue': b},
        final int i => {'integerValue': '$i'},
        final double d => {'doubleValue': d},
        final DateTime t => {'timestampValue': t.toUtc().toIso8601String()},
        final String s => {'stringValue': s},
        final List l => {
            'arrayValue': {'values': [for (final x in l) encode(x)]}
          },
        final Map m => {
            'mapValue': {
              'fields': {for (final e in m.entries) '${e.key}': encode(e.value)}
            }
          },
        _ => {'stringValue': '$v'},
      };

  static Doc _fields(Map f) => {for (final e in f.entries) '${e.key}': decode(e.value as Map)};

  /// Times come back as milliseconds, so every app's «at» reads alike.
  static Object? decode(Map v) {
    final k = v.keys.first as String;
    final x = v[k];
    return switch (k) {
      'integerValue' => int.parse('$x'),
      'doubleValue' => (x as num).toDouble(),
      'timestampValue' => DateTime.parse('$x').millisecondsSinceEpoch,
      'arrayValue' => [for (final e in ((x as Map)['values'] as List? ?? const [])) decode(e as Map)],
      'mapValue' => _fields((x as Map)['fields'] as Map? ?? const {}),
      'nullValue' => null,
      _ => x,
    };
  }
}
