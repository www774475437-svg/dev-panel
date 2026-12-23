import 'package:flutter/material.dart';
import '../theme.dart';
import '../apps_registry.dart';
import '../services/hub_service.dart';
import '../models.dart';

/// محادثة واحدة: أقرأ الرسالة وأردّ عليها، والرد يذهب إلى تطبيقها.
class ChatScreen extends StatefulWidget {
  final AppEntry app;
  final HubMessage message;
  const ChatScreen({super.key, required this.app, required this.message});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _c = TextEditingController();
  bool _sending = false;

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    setState(() => _sending = true);
    try {
      await HubService.I.reply(widget.app, widget.message.id, t);
      _c.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(children: [
          // الرأس
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              _CircleBtn(icon: Icons.chevron_right, onTap: () => Navigator.pop(context)),
              Expanded(
                child: Column(children: [
                  Text(widget.message.sender,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: Image.asset('assets/images/${widget.app.icon}', width: 18, height: 18)),
                    const SizedBox(width: 6),
                    Text(widget.app.name,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF7A521C))),
                  ]),
                ]),
              ),
              const SizedBox(width: 46),
            ]),
          ),
          Expanded(
            child: ListView(
              reverse: true,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              children: [
                _Bubble(text: widget.message.text, fromMe: false),
              ],
            ),
          ),
          // صندوق الرد
          Padding(
            padding: EdgeInsets.fromLTRB(16, 6, 16, MediaQuery.of(context).viewInsets.bottom + 12),
            child: Row(children: [
              Expanded(
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                  child: TextField(
                    controller: _c,
                    textDirection: TextDirection.rtl,
                    decoration: const InputDecoration(border: InputBorder.none, hintText: 'اكتب ردّك…'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _sending ? null : _send,
                child: Container(
                  width: 52, height: 52,
                  decoration: const BoxDecoration(color: C.gold, shape: BoxShape.circle),
                  child: _sending
                      ? const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.arrow_upward_rounded, color: Colors.white),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  final bool fromMe;
  const _Bubble({required this.text, required this.fromMe});
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: fromMe ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 272),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: fromMe ? C.gold : Colors.white,
          borderRadius: const BorderRadius.all(Radius.circular(20)),
        ),
        child: Text(text, style: TextStyle(fontSize: 15, height: 1.6, color: fromMe ? Colors.white : C.ink)),
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleBtn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 46, height: 46,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: Icon(icon, color: C.gold),
        ),
      );
}
