/// رسالة واصلة من أحد التطبيقات.
class HubMessage {
  final String appId; // من أي تطبيق
  final String id; // معرّف الرسالة في مشروعه
  final String kind; // message | report | question | request
  final String sender; // اسم المرسِل (كما يرسله التطبيق)
  final String text; // آخر نص
  final DateTime? time;
  final bool unread;

  const HubMessage({
    required this.appId,
    required this.id,
    required this.kind,
    required this.sender,
    required this.text,
    this.time,
    this.unread = true,
  });

  factory HubMessage.fromMap(String appId, String id, String kind, Map<String, dynamic> m) {
    DateTime? t;
    final raw = m['time'] ?? m['createdAt'] ?? m['date'] ?? m['ts'];
    if (raw is int) t = DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is String) t = DateTime.tryParse(raw);
    // Firestore Timestamp يأتي بحقل toDate عبر cloud_firestore، يُعالَج في الخدمة.
    return HubMessage(
      appId: appId,
      id: id,
      kind: kind,
      sender: (m['name'] ?? m['sender'] ?? m['user'] ?? 'مجهول').toString(),
      text: (m['text'] ?? m['message'] ?? m['body'] ?? m['question'] ?? '').toString(),
      time: t,
      unread: (m['read'] ?? m['seen'] ?? false) == false,
    );
  }
}

/// رسالة واحدة داخل محادثة (للرد).
class ChatLine {
  final String id;
  final String text;
  final bool fromMe; // رد المطوّر
  final DateTime? time;
  const ChatLine({required this.id, required this.text, required this.fromMe, this.time});
}

/// إحصائيات تطبيق واحد.
class AppStats {
  final String appId;
  final int members; // الأعضاء/المنضمّون
  final int activeWeek; // نشطون هذا الأسبوع
  final int unread; // رسائل جديدة
  final int forum; // عناصر المنتدى
  const AppStats({
    required this.appId,
    this.members = 0,
    this.activeWeek = 0,
    this.unread = 0,
    this.forum = 0,
  });
}
