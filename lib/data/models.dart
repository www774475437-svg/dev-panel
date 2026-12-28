import '../services/fire.dart';

/// A conversation with one person in one app.
class Thread {
  final String app, key, name, last, tag, no;
  final int at;

  /// The person wrote last and waits for an answer.
  bool waiting;

  /// The last word is his own (or a supervisor's: then [by] names him), when it was said, and whether it was read.
  final bool answered;
  final int answeredAt;
  final String by;
  final bool? read;

  /// Opened inside the app itself but never answered.
  final bool openedOnly;

  /// A question meant for the sheikh, not for the developer.
  final bool forSheikh;

  /// The app's own documents the thread was made from (for the apps that keep no thread of their own).
  final List<Doc> docs;
  Thread(this.app, this.key,
      {required this.name, required this.last, required this.at, this.waiting = false, this.answered = false, this.answeredAt = 0, this.by = '', this.read, this.openedOnly = false, this.tag = '', this.no = '', this.forSheikh = false, this.docs = const []});
  String get id => '$app/$key';
}

class Bubble {
  final String text, who;
  final int at;
  final bool mine;
  const Bubble(this.text, this.at, {this.mine = false, this.who = ''});
}

class Act {
  final String label, ask;
  final bool danger;
  final Future<void> Function() run;
  const Act(this.label, this.run, {this.danger = false, this.ask = ''});
}

class Report {
  final String app, id, title, text, by, email;
  final int at;
  final List<Act> acts;
  const Report(this.app, this.id, {required this.title, required this.text, this.by = '', this.email = '', this.at = 0, this.acts = const []});
}

class Stat {
  final String label;
  final num? value;
  const Stat(this.label, this.value);
  Map<String, dynamic> toJson() => {'l': label, 'v': value};
  factory Stat.fromJson(Map m) => Stat('${m['l']}', m['v'] as num?);
}

class StatGroup {
  final String title;
  final List<Stat> items;

  /// What exactly these numbers count, in one plain sentence.
  final String note;
  const StatGroup(this.title, this.items, {this.note = ''});
  Map<String, dynamic> toJson() => {'t': title, 'n': note, 'i': [for (final x in items) x.toJson()]};
  factory StatGroup.fromJson(Map m) => StatGroup('${m['t']}', [for (final x in m['i'] as List) Stat.fromJson(x as Map)], note: '${m['n'] ?? ''}');
}

/// One day of a chart.
class DayPoint {
  final DateTime day;
  final num v;
  const DayPoint(this.day, this.v);
}

class AppStats {
  final List<StatGroup> groups;
  final List<DayPoint> days;
  final String daysTitle;

  /// The four numbers every app is compared by; null where the app does not count them.
  final int? users, newWeek, activeDay, activeWeek;

  /// When it was read (ms), and what could not be read.
  final int at;
  final String error;
  const AppStats(
      {this.groups = const [], this.days = const [], this.daysTitle = '', this.users, this.newWeek, this.activeDay, this.activeWeek, this.at = 0, this.error = ''});

  Map<String, dynamic> toJson() => {
        'g': [for (final g in groups) g.toJson()],
        'd': [for (final d in days) [d.day.millisecondsSinceEpoch, d.v]],
        'dt': daysTitle,
        'u': users,
        'n': newWeek,
        'a': activeDay,
        'w': activeWeek,
        'at': at,
        'e': error,
      };
  factory AppStats.fromJson(Map m) => AppStats(
        groups: [for (final g in m['g'] as List) StatGroup.fromJson(g as Map)],
        days: [for (final d in m['d'] as List) DayPoint(DateTime.fromMillisecondsSinceEpoch((d as List)[0] as int), d[1] as num)],
        daysTitle: '${m['dt']}',
        users: m['u'] as int?,
        newWeek: m['n'] as int?,
        activeDay: m['a'] as int?,
        activeWeek: m['w'] as int?,
        at: m['at'] as int? ?? 0,
        error: '${m['e'] ?? ''}',
      );
}

/// One line of a list inside a feature.
class FRow {
  final String title, sub, trail;

  /// Asks for the eye: a fault, something waiting.
  final bool hot;
  final List<Act> acts;
  const FRow(this.title, {this.sub = '', this.trail = '', this.hot = false, this.acts = const []});
}

class FSection {
  final String title, note;
  final List<FRow> rows;
  const FSection(this.title, this.rows, {this.note = ''});
}

/// What one feature shows when opened.
class FData {
  final List<StatGroup> groups;
  final List<DayPoint> days;
  final String daysTitle, note;
  final List<FSection> sections;
  const FData({this.groups = const [], this.days = const [], this.daysTitle = '', this.note = '', this.sections = const []});
}

/// Something one app has of its own: its readers, its faults, its orders… [icon] is a name the screens know.
class Feature {
  final String id, title, sub, icon;
  final Future<FData> Function() load;
  const Feature(this.id, this.title, this.sub, this.icon, this.load);
}

class Helper {
  final String id, name, role;
  const Helper(this.id, this.name, this.role);
}

/// What GitHub and the App Store say of an app.
class Outside {
  final int? downloads;
  final String tag, store, storeUrl, build;
  final bool? buildOk;
  final int buildAt, at;
  const Outside({this.downloads, this.tag = '', this.store = '', this.storeUrl = '', this.build = '', this.buildOk, this.buildAt = 0, this.at = 0});
  Map<String, dynamic> toJson() => {'d': downloads, 't': tag, 's': store, 'u': storeUrl, 'b': build, 'o': buildOk, 'ba': buildAt, 'at': at};
  factory Outside.fromJson(Map m) => Outside(
      downloads: m['d'] as int?,
      tag: '${m['t']}',
      store: '${m['s']}',
      storeUrl: '${m['u']}',
      build: '${m['b']}',
      buildOk: m['o'] as bool?,
      buildAt: m['ba'] as int? ?? 0,
      at: m['at'] as int? ?? 0);
}
