import 'package:firebase_core/firebase_core.dart';

/// كيف تُقرأ رسائل كل تطبيق وإحصائياته.
enum Backend { firestore, realtimeDb, telegramOnly, none }

/// خريطة ربط تطبيق واحد بلوحة المطوّر.
class AppEntry {
  final String id; // معرّف داخلي
  final String name; // الاسم الظاهر
  final String icon; // اسم ملف الأيقونة في assets/images
  final String repo; // مستودعه في GitHub
  final Backend backend;

  /// إعدادات Firebase لمشروع هذا التطبيق.
  /// المفاتيح تضعها أنت بيدك في ملف lib/secrets/<id>.dart (لا تُكتب هنا).
  final FirebaseOptions? options;

  /// مسارات القراءة داخل مشروع التطبيق.
  final String? messagesPath; // رسائل الناس إلى المطوّر
  final String? reportsPath; // بلاغات الأخطاء
  final String? statsPath; // وثيقة الإحصائيات (خانة المطوّر)

  /// روابط التطبيق.
  final String? site;
  final String? testflight;

  /// حالة الظهور في اللوحة (يتحكم بها من داخل التطبيق، وتُحفظ محليًّا).
  const AppEntry({
    required this.id,
    required this.name,
    required this.icon,
    required this.repo,
    required this.backend,
    this.options,
    this.messagesPath,
    this.reportsPath,
    this.statsPath,
    this.site,
    this.testflight,
  });

  bool get linked => backend == Backend.firestore || backend == Backend.realtimeDb;
}

/// كل التطبيقات. الربط الفعلي (messagesPath/statsPath) مأخوذ مما وجدته في
/// مستودعاتك؛ وإعدادات Firebase تُملأ من ملفات lib/secrets بيدك.
const List<AppEntry> kApps = [
  AppEntry(
    id: 'tibyan', name: 'تبيان القرآن', icon: 'tibyan.jpg', repo: 'smart-mushaf',
    backend: Backend.firestore,
    messagesPath: 'devMessages', reportsPath: 'reports', statsPath: 'adminData/stats',
  ),
  AppEntry(
    id: 'chroma', name: 'القرآن كروما', icon: 'chroma.jpg', repo: 'quran-chroma',
    backend: Backend.firestore,
    messagesPath: 'messages', reportsPath: 'reports', statsPath: 'adminData/stats',
  ),
  AppEntry(
    id: 'muntaqayat', name: 'منتقيات الشعر', icon: 'muntaqayat.jpg', repo: 'muntaqayat',
    backend: Backend.firestore,
    messagesPath: 'messages', reportsPath: 'reports', statsPath: 'stats/overview',
  ),
  AppEntry(
    id: 'ibn', name: 'ابن الشابرة', icon: 'ibn.jpg', repo: 'ibn-alshabira',
    backend: Backend.firestore,
    messagesPath: 'questions', reportsPath: 'reports', statsPath: 'adminData/stats',
  ),
  AppEntry(
    id: 'alemad', name: 'الشيخ سلمان العماد', icon: 'alemad.jpg', repo: 'alemad',
    backend: Backend.firestore,
    messagesPath: 'questions', reportsPath: 'reports', statsPath: 'adminData/stats',
  ),
  AppEntry(
    id: 'sada', name: 'صدى السلفية', icon: 'sada.jpg', repo: 'sada-app',
    backend: Backend.firestore,
    messagesPath: 'adminMessages', reportsPath: 'forumReports', statsPath: 'adminData/stats',
  ),
  AppEntry(
    id: 'alaudi', name: 'الشيخ موفق العودي', icon: 'alaudi.jpg', repo: 'alaudi',
    backend: Backend.firestore,
    messagesPath: 'adminMessages', reportsPath: 'forumReports', statsPath: 'adminData/stats',
  ),
  AppEntry(
    id: 'library', name: 'مكتبة العلماء السلفية', icon: 'library.jpg', repo: 'salafi-library',
    backend: Backend.firestore,
    messagesPath: 'messages', reportsPath: 'reports', statsPath: 'stats/overview',
  ),
  AppEntry(
    id: 'ledger', name: 'دفتر الحسابات الذكي', icon: 'ledger.jpg', repo: 'smart-ledger',
    backend: Backend.firestore,
    messagesPath: 'requests', statsPath: 'stats/overview',
  ),
  AppEntry(
    id: 'masjid', name: 'ترجمة المسجد', icon: 'masjid.jpg', repo: 'masjid-translate',
    backend: Backend.telegramOnly, site: null,
  ),
  AppEntry(
    id: 'masmou3', name: 'مسموع', icon: 'masmou3.jpg', repo: 'masmou3',
    backend: Backend.telegramOnly,
  ),
  AppEntry(
    id: 'sathi', name: 'سطحي', icon: 'sathi.jpg', repo: 'sathi',
    backend: Backend.telegramOnly,
  ),
  AppEntry(
    id: 'sanad', name: 'سند', icon: 'sanad.jpg', repo: 'sanad',
    backend: Backend.firestore, statsPath: 'stats/overview',
  ),
  AppEntry(
    id: 'bahth', name: 'بحث المصادر', icon: 'bahth.jpg', repo: 'bahth-almasader',
    backend: Backend.telegramOnly,
  ),
  AppEntry(
    id: 'haramain', name: 'الحرمين للأغذية', icon: 'haramain.jpg', repo: 'alharamain-foods',
    backend: Backend.firestore, statsPath: 'stats/overview',
  ),
  AppEntry(
    id: 'zaqri', name: 'جمعية آل الزوقري', icon: 'zaqri.jpg', repo: '-alzaqri-association',
    backend: Backend.none,
  ),
  AppEntry(
    id: 'droubi', name: 'الدروبي', icon: 'droubi.jpg', repo: 'aldroubi',
    backend: Backend.none,
  ),
  AppEntry(
    id: 'mufarrigh', name: 'مفرّغ', icon: 'masmou3.jpg', repo: 'mufarrigh-bot',
    backend: Backend.none,
  ),
];
