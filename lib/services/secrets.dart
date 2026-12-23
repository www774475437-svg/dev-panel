import 'package:firebase_core/firebase_core.dart';

/// إعدادات Firebase لكل تطبيق — تضعها أنت بيدك.
///
/// لكل تطبيق تريد ربطه، انسخ إعداداته من مشروعه في Firebase (apiKey وappId
/// وprojectId وmessagingSenderId) وضعها هنا تحت معرّف التطبيق نفسه.
/// ما يبقى فارغًا يظهر في اللوحة لكن بلا رسائل ولا إحصائيات حتى تملأه.
///
/// لا تُرفع هذه القيم إلى مستودع عام؛ وأنا لا أكتب أيًّا منها.
const Map<String, FirebaseOptions> kSecrets = {
  // مثال (املأ القيم):
  // 'tibyan': FirebaseOptions(
  //   apiKey: '...', appId: '...', projectId: '...', messagingSenderId: '...',
  // ),
};
