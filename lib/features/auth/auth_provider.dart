// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/foundation.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/session_storage.dart';
import '../../core/utils/json_utils.dart';

class AuthProvider extends ChangeNotifier {
  bool ready = false;
  String? token;
  Map<String, dynamic> user = {};
  bool mustChange = false;

  bool get loggedIn => token != null && token!.isNotEmpty;
  final ApiClient _api = ApiClient.i;

  Future<void> _loadSession() async {
    token = await SessionStorage.token();
    user = (await SessionStorage.user()) ?? {};
    mustChange = await SessionStorage.mustChange();
  }

  Future<void> init() async {
    try {
      // Si la lectura se traba o falla, no dejamos la app cargando para siempre.
      await _loadSession().timeout(const Duration(seconds: 6));
    } catch (_) {
      token = null;
      user = {};
      mustChange = false;
      try {
        await SessionStorage.clear();
      } catch (_) {}
    } finally {
      ready = true;
      notifyListeners();
    }
    if (loggedIn) {
      try {
        await refreshUser();
      } catch (_) {}
    }
  }

  Future<void> refreshUser() async {
    final r = await _api.get('/auth/me');
    user = asMap(r['usuario']);
    await SessionStorage.setUser(user);
    notifyListeners();
  }

  Future<void> login(String correo, String clave) async {
    final r = await _api.post('/auth/login', data: {'correo': correo, 'clave': clave});
    final t = toS(r['token']);
    final u = asMap(r['usuario']);
    final must = toB(r['debe_cambiar_clave']);
    await SessionStorage.save(token: t, expira: toS(r['expira']), mustChange: must, user: u);
    token = t;
    user = u;
    mustChange = must;
    notifyListeners();
  }

  Future<String> register(Map<String, dynamic> data) async {
    final r = await _api.post('/usuarios', data: data);
    return toS(r['mensaje'], 'Usuario creado');
  }

  /// Devuelve la clave temporal que entrega el API.
  Future<String> reset(String correo) async {
    final r = await _api.post('/auth/reset', data: {'correo': correo});
    return toS(r['clave_temporal']);
  }

  Future<void> changePassword({String? actual, required String nueva}) async {
    await _api.post('/auth/cambiar-clave', data: {
      if (actual != null && actual.isNotEmpty) 'actual': actual,
      'nueva': nueva,
    });
    mustChange = false;
    await SessionStorage.setMustChange(false);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {}
    await forceLogout();
  }

  Future<void> forceLogout() async {
    await SessionStorage.clear();
    token = null;
    user = {};
    mustChange = false;
    notifyListeners();
  }
}