import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStorage {
  static const FlutterSecureStorage _s = FlutterSecureStorage();

  static Future<void> save({
    required String token,
    String? expira,
    required bool mustChange,
    required Map<String, dynamic> user,
  }) async {
    await _s.write(key: 'token', value: token);
    await _s.write(key: 'expira', value: expira ?? '');
    await _s.write(key: 'must_change', value: mustChange ? '1' : '0');
    await _s.write(key: 'user', value: jsonEncode(user));
  }

  static Future<String?> token() => _s.read(key: 'token');

  static Future<bool> mustChange() async =>
      (await _s.read(key: 'must_change')) == '1';

  static Future<void> setMustChange(bool v) =>
      _s.write(key: 'must_change', value: v ? '1' : '0');

  static Future<Map<String, dynamic>?> user() async {
    final raw = await _s.read(key: 'user');
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setUser(Map<String, dynamic> u) =>
      _s.write(key: 'user', value: jsonEncode(u));

  static Future<void> clear() => _s.deleteAll();
}
