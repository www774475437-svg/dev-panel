import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;

import '../data/apps.dart';
import 'fb_config.dart';

/// He closed Google's page himself.
class Cancelled implements Exception {}

/// Google's own sign-in page, opened by the iPhone itself. The password is typed at Google; the panel gets
/// only a proof of who he is, good for the one app it was asked for.
class Google {
  static String _rnd() => base64UrlEncode(List.generate(32, (_) => Random.secure().nextInt(256))).replaceAll('=', '');

  static Future<String> _page(String url, String scheme) async {
    try {
      return await FlutterWebAuth2.authenticate(url: url, callbackUrlScheme: scheme);
    } on PlatformException catch (e) {
      if (e.code.toUpperCase().contains('CANCEL')) throw Cancelled();
      rethrow;
    }
  }

  static Future<String> idToken(String app, FbConfig c) async {
    if (app == 'chroma') {
      // This app has no iPhone client of its own: its site's page gives the proof back, as it does for the app.
      final back = Uri.parse(await _page('https://chromaquran.com/gauth.html', 'qcauth'));
      if (!RegExp(r'^[\w.-]{20,}$').hasMatch(back.fragment)) throw const FormatException('token');
      return back.fragment;
    }
    final scheme = 'com.googleusercontent.apps.${c.iosClient}', client = '${c.iosClient}.apps.googleusercontent.com';
    final redirect = '$scheme:/oauth2redirect', ver = _rnd(), state = _rnd();
    final u = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': client,
      'redirect_uri': redirect,
      'response_type': 'code',
      'scope': 'openid email profile',
      'code_challenge': base64UrlEncode(sha256.convert(ascii.encode(ver)).bytes).replaceAll('=', ''),
      'code_challenge_method': 'S256',
      'state': state,
      'login_hint': kDevEmail,
    });
    final back = Uri.parse(await _page('$u', scheme)).queryParameters;
    if (back['error'] == 'access_denied') throw Cancelled();
    if (back['state'] != state || (back['code'] ?? '').isEmpty) throw FormatException(back['error'] ?? 'state');
    final r = await http.post(Uri.parse('https://oauth2.googleapis.com/token'),
        body: {'client_id': client, 'code': back['code'], 'code_verifier': ver, 'grant_type': 'authorization_code', 'redirect_uri': redirect}).timeout(const Duration(seconds: 25));
    final m = jsonDecode(r.body) as Map;
    if (r.statusCode != 200 || m['id_token'] == null) throw FormatException('${m['error'] ?? r.statusCode}');
    return '${m['id_token']}';
  }
}
