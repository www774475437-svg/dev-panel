import 'package:flutter/material.dart';
import '../theme.dart';
import '../apps_registry.dart';
import '../services/hub_service.dart';
import '../models.dart';
import 'chat_screen.dart';

/// الرسائل: كل ما يصل من كل التطبيقات في مكان واحد، مع معرفة مصدر كل رسالة.
class MessagesScreen extends StatefulWidget {
  final String? filter; // معرّف تطبيق لتصفية رسائله وحده
  const MessagesScreen({super.key, this.filter});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  late String? _filter = widget.filter;

  @override
  Widget build(BuildContext context) {
    final linked = kApps.where((a) => a.linked && a.messagesPath != null).toList();
    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<HubMessage>>(
        stream: HubService.I.allMessages(),
        builder: (context, snap) {
          var msgs = snap.data ?? const <HubMessage>[];
          if (_filter != null) msgs = msgs.where((m) => m.appId == _filter).toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text('الرسائل', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
              ),
            ),
            SizedBox(
              height: 60,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                children: [
                  _Chip(label: 'الكل', on: _filter == null, onTap: () => setState(() => _filter = null)),
                  for (final a in linked)
                    _Chip(
                      icon: a.icon,
                      label: a.name.split(' ').first,
                      on: _filter == a.id,
                      onTap: () => setState(() => _filter = a.id),
                    ),
                ],
              ),
            ),
            Expanded(
              child: msgs.isEmpty
                  ? const Center(
                      child: Text('لا رسائل', style: TextStyle(color: C.sub, fontWeight: FontWeight.w600)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                      itemCount: msgs.length,
                      separatorBuilder: (_, __) =>
                          const Padding(padding: EdgeInsets.only(right: 72), child: Divider(height: 1, color: C.line)),
                      itemBuilder: (_, i) => _MsgTile(m: msgs[i]),
                    ),
            ),
          ]);
        },
      ),
    );
  }
}

class _MsgTile extends StatelessWidget {
  final HubMessage m;
  const _MsgTile({required this.m});
  @override
  Widget build(BuildContext context) {
    final app = kApps.firstWhere((a) => a.id == m.appId);
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(app: app, message: m))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Image.asset('assets/images/${app.icon}', width: 46, height: 46, fit: BoxFit.cover)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(m.sender,
                        style: TextStyle(fontSize: 15.5, fontWeight: m.unread ? FontWeight.w700 : FontWeight.w500))),
                if (m.unread) Container(width: 9, height: 9, decoration: const BoxDecoration(color: Color(0xFFB07A22), shape: BoxShape.circle)),
              ]),
              Text(m.text,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: m.unread ? C.ink : C.sub)),
              Text('${app.name} · ${_kind(m.kind)}',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF7A521C), fontWeight: FontWeight.w500)),
            ]),
          ),
        ]),
      ),
    );
  }

  String _kind(String k) => switch (k) {
        'report' => 'بلاغ',
        'question' => 'سؤال للشيخ',
        'request' => 'طلب',
        _ => 'رسالة',
      };
}

class _Chip extends StatelessWidget {
  final String label;
  final String? icon;
  final bool on;
  final VoidCallback onTap;
  const _Chip({required this.label, this.icon, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
              color: on ? C.ink : C.card, borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            if (icon != null) ...[
              ClipRRect(borderRadius: BorderRadius.circular(6), child: Image.asset('assets/images/$icon', width: 24, height: 24)),
              const SizedBox(width: 7),
            ],
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? Colors.white : C.ink)),
          ]),
        ),
      ),
    );
  }
}
