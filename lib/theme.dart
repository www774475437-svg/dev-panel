import 'package:flutter/material.dart';

/// ألوان «لوحة المطوّر» — بنفس روح «صدى» و«تبيان القرآن»: كريمي وذهبي، بأسلوب أبل.
class C {
  static const bg = Color(0xFFF2F2F7); // خلفية
  static const card = Color(0xFFFFFFFF); // بطاقات
  static const ink = Color(0xFF1F1B14); // النص الأساسي
  static const sub = Color(0xFF6F6A5F); // النص الثانوي
  static const gold = Color(0xFF8A5E24); // الذهبي الأساسي
  static const goldSoft = Color(0xFFC9A24A); // ذهبي فاتح
  static const goldWash = Color(0x2EC9A24A); // خلفية الزر النشط
  static const line = Color(0xFFECEAE4); // فواصل
  static const green = Color(0xFF1F7A53); // يعمل
  static const red = Color(0xFFC93A3A); // تنبيه/جديد
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.gold,
      primary: C.gold,
      surface: C.card,
      background: C.bg,
    ),
  );
  return base.copyWith(
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink),
  );
}

/// أرقام عربية غربية 1 2 3 (لا هندية)، كما طلب في كل تطبيقاته.
String digits(Object n) => n.toString();
