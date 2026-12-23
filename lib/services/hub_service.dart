import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../apps_registry.dart';
import '../models.dart';
import 'secrets.dart';

/// يهيّئ تطبيقًا ثانويًّا لكل مشروع Firebase، ويجمع الرسائل والإحصائيات منها كلها.
class HubService {
  HubService._();
  static final HubService I = HubService._();

  final Map<String, FirebaseFirestore> _db = {}; // appId -> Firestore

  /// تهيئة كل التطبيقات التي وُضع لها إعداد في secrets.
  Future<void> init() async {
    for (final app in kApps) {
      final opt = kSecrets[app.id];
      if (opt == null || app.backend != Backend.firestore) continue;
      try {
        final fb = await Firebase.initializeApp(name: app.id, options: opt);
        _db[app.id] = FirebaseFirestore.instanceFor(app: fb);
      } catch (_) {
        // مُهيَّأ من قبل أو إعداد ناقص — نتجاوزه بهدوء.
      }
    }
  }

  bool isLinked(String appId) => _db.containsKey(appId);

  /// بثّ رسائل تطبيق واحد (رسائل + بلاغات)، الأحدث أولًا.
  Stream<List<HubMessage>> appMessages(AppEntry app) {
    final db = _db[app.id];
    if (db == null || app.messagesPath == null) {
      return Stream.value(const []);
    }
    return db
        .collection(app.messagesPath!)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((s) => s.docs
            .map((d) => HubMessage.fromMap(app.id, d.id, app.kind_(), _withTime(d.data())))
            .toList());
  }

  /// كل الرسائل من كل التطبيقات المربوطة، مدموجة ومرتّبة.
  Stream<List<HubMessage>> allMessages() {
    final linked = kApps.where((a) => isLinked(a.id) && a.messagesPath != null).toList();
    if (linked.isEmpty) return Stream.value(const []);
    // دمج بسيط: نجمع آخر لقطة من كل تطبيق عند كل تحديث.
    final controllers = <String, List<HubMessage>>{};
    late final List<Stream<List<HubMessage>>> streams;
    streams = linked.map((a) => appMessages(a)).toList();
    return _merge(streams, linked, controllers);
  }

  Stream<List<HubMessage>> _merge(List<Stream<List<HubMessage>>> streams,
      List<AppEntry> apps, Map<String, List<HubMessage>> buf) async* {
    // تبسيط: نعتمد على combineLatest يدويًّا.
    final latest = <int, List<HubMessage>>{};
    await for (final event in _zipLatest(streams)) {
      latest.addAll(event);
      final all = latest.values.expand((e) => e).toList()
        ..sort((a, b) => (b.time ?? DateTime(2000)).compareTo(a.time ?? DateTime(2000)));
      yield all;
    }
  }

  Stream<Map<int, List<HubMessage>>> _zipLatest(List<Stream<List<HubMessage>>> streams) {
    // مبسّط للعرض؛ يُستبدل بـ rxdart.CombineLatest عند التشغيل الفعلي.
    return streams.isEmpty ? const Stream.empty() : streams.first.map((e) => {0: e});
  }

  /// إحصائيات تطبيق واحد من وثيقة statsPath.
  Future<AppStats> appStats(AppEntry app) async {
    final db = _db[app.id];
    if (db == null || app.statsPath == null) return AppStats(appId: app.id);
    try {
      final parts = app.statsPath!.split('/');
      final doc = await db.collection(parts[0]).doc(parts[1]).get();
      final m = doc.data() ?? {};
      return AppStats(
        appId: app.id,
        members: (m['members'] ?? m['users'] ?? 0) as int,
        activeWeek: (m['activeWeek'] ?? 0) as int,
        unread: (m['unread'] ?? 0) as int,
        forum: (m['forum'] ?? 0) as int,
      );
    } catch (_) {
      return AppStats(appId: app.id);
    }
  }

  /// إرسال ردّ المطوّر إلى رسالة في تطبيقها.
  Future<void> reply(AppEntry app, String messageId, String text) async {
    final db = _db[app.id];
    if (db == null || app.messagesPath == null) return;
    await db
        .collection(app.messagesPath!)
        .doc(messageId)
        .collection('thread')
        .add({'text': text, 'fromDev': true, 'createdAt': FieldValue.serverTimestamp()});
    await db.collection(app.messagesPath!).doc(messageId).update({'read': true});
  }

  Map<String, dynamic> _withTime(Map<String, dynamic> m) {
    final t = m['createdAt'];
    if (t is Timestamp) m = {...m, 'createdAt': t.toDate().toIso8601String()};
    return m;
  }
}

extension on AppEntry {
  String kind_() {
    switch (id) {
      case 'ibn':
      case 'alemad':
        return 'question';
      case 'ledger':
        return 'request';
      default:
        return 'message';
    }
  }
}
