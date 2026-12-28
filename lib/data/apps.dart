/// One of his apps, as the panel knows it.
class AppDef {
  final String id, name, repo, icon, bundle, site, api, play;

  /// Where its readers write to him, when it is not inside the app itself.
  final String contact;

  /// True for an app he added from inside the panel.
  final bool custom;
  const AppDef(this.id, this.name, this.repo,
      {this.icon = '', this.bundle = '', this.site = '', this.api = '', this.play = '', this.contact = '', this.custom = false});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'repo': repo, 'bundle': bundle, 'site': site};
  factory AppDef.fromJson(Map m) =>
      AppDef('${m['id']}', '${m['name']}', '${m['repo'] ?? ''}', bundle: '${m['bundle'] ?? ''}', site: '${m['site'] ?? ''}', custom: true);
}

const kOwner = 'www774475437-svg';
const kDevEmail = 'www774475437@gmail.com';

const kApps = <AppDef>[
  AppDef('tibyan', 'تبيان القرآن', 'smart-mushaf', icon: 'tibyan.jpg', bundle: 'com.abualathari.smartMushaf'),
  AppDef('chroma', 'القرآن كروما', 'quran-chroma', icon: 'chroma.jpg', bundle: 'com.abualathari.quranChroma', site: 'https://chromaquran.com'),
  AppDef('muntaqayat', 'منتقيات الشعر', 'muntaqayat', icon: 'muntaqayat.jpg', bundle: 'com.muntaqayat.muntaqayat', site: 'https://muntaqayat.com'),
  AppDef('ibnshabira', 'ابن الشابرة', 'ibn-alshabira', icon: 'ibn.jpg', bundle: 'com.ibnalshabira.ibnAlshabira', site: 'https://ibnalshabira.com'),
  AppDef('salman', 'الشيخ سلمان العماد', 'alemad', icon: 'alemad.jpg', bundle: 'com.alemad.alemad', site: 'https://$kOwner.github.io/alemad/'),
  AppDef('sada', 'صدى السلفية', 'sada-app',
      icon: 'sada.jpg', bundle: 'com.abualathari.sada', api: 'https://sada-bot.www774475437.workers.dev/app/stats'),
  AppDef('alaudi', 'الشيخ موفق العودي', 'alaudi',
      icon: 'alaudi.jpg', bundle: 'com.abualathari.alaudi', api: 'https://muwaffaq-transfer.www774475437.workers.dev/app/stats'),
  AppDef('alhashidi', 'الشيخ فيصل الحاشدي', 'alhashidi', icon: 'alhashidi.jpg', bundle: 'com.abualathari.alhashidi', site: 'https://faisalalhashidi.com'),
  AppDef('library', 'مكتبة العلماء السلفية', 'salafi-library', icon: 'library.jpg', bundle: 'com.abualathari.salafiLibrary'),
  AppDef('ledger', 'دفتر الحسابات الذكي', 'smart-ledger', icon: 'ledger.jpg', bundle: 'com.abualathari.smartLedger'),
  AppDef('masjid', 'ترجمة المسجد', 'masjid-translate', icon: 'masjid.jpg', bundle: 'com.abualathari.masjidTranslate'),
  AppDef('masmou3', 'مسموع', 'masmou3', icon: 'masmou3.jpg', bundle: 'com.abualathari.masmou', contact: 'المراسلة فيه تفتح تيليجرام'),
  AppDef('sathi', 'سطحي', 'sathi', icon: 'sathi.jpg', bundle: 'com.abualathari.sathi', contact: 'المراسلة فيه تفتح تيليجرام'),
  AppDef('sanad', 'سند', 'sanad', icon: 'sanad.jpg', bundle: 'com.alathari.sanad', contact: 'ليس فيه مراسلة'),
  AppDef('bahth', 'بحث المصادر', 'bahth-almasader', icon: 'bahth.jpg', contact: 'المراسلة فيه تفتح تيليجرام'),
  AppDef('haramain', 'الحرمين للأغذية', 'alharamain-foods', icon: 'haramain.jpg', contact: 'ليس فيه مراسلة'),
  AppDef('zaqri', 'جمعية آل الزوقري', '-alzaqri-association', icon: 'zaqri.jpg', contact: 'ليس فيه مراسلة'),
  AppDef('droubi', 'الدروبي', 'aldroubi', icon: 'droubi.jpg', contact: 'ليس فيه مراسلة'),
  AppDef('mufarrigh', 'مفرّغ', 'mufarrigh-bot', contact: 'بوت في تيليجرام'),
];
