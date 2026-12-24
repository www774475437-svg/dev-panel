import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/hub.dart';
import 'app_page.dart';
import 'inbox.dart';
import 'kit.dart';

/// One search for everything in the panel: people, what they wrote, and the apps.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

/// Letters that people write in more than one way are made one.
String plain(String s) => s
    .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .toLowerCase();

class _SearchPageState extends State<SearchPage> {
  final _q = TextEditingController();
  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hub.I,
        builder: (context, _) {
          final h = Hub.I, q = plain(_q.text.trim());
          bool has(String s) => plain(s).contains(q);
          final apps = q.isEmpty ? h.shown.take(6).toList() : [for (final a in h.shown) if (has(a.name)) a];
          final people = q.isEmpty ? const [] : [for (final t in h.threads) if (has('${t.name} ${t.last} ${t.no} ${h.notes[t.id] ?? ''}')) t].take(40).toList();
          return Page1(title: 'بحث', children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
              child: Field1(_q, 'اسم شخص، أو كلمة كتبها، أو تطبيق',
                  focus: true, onChanged: (_) => setState(() {}), lead: Padding(padding: const EdgeInsetsDirectional.only(start: 13), child: Icon(CupertinoIcons.search, size: 18, color: mutedOf(context)))),
            ),
            if (q.isNotEmpty && apps.isEmpty && people.isEmpty) const Empty(CupertinoIcons.search, 'لا نتيجة'),
            if (people.isNotEmpty) ...[const Head('الرسائل'), Rows([for (final t in people) ThreadTile(t)])],
            if (apps.isNotEmpty) ...[
              const Head('التطبيقات'),
              Rows([for (final a in apps) RowTile(lead: AppIcon(a, size: 38), title: a.name, onTap: () => go(context, AppPage(a)))]),
            ],
          ]);
        },
      );
}
