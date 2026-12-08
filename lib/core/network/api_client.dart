import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../storage/session_storage.dart';
import '../utils/json_utils.dart';
import 'api_exceptions.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class AuthEvents {
  /// Se invoca cuando el API responde 401 (token inválido/expirado).
  static void Function()? onUnauthorized;
}

class ApiClient {
  ApiClient._() {
    dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 45),
      headers: {'Accept': 'application/json'},
    ));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: _onRequest,
      onResponse: _onResponse,
      onError: _onError,
    ));
  }

  static final ApiClient i = ApiClient._();
  late final Dio dio;
  bool _rateDialogOpen = false;

  /// Endpoints que van SIEMPRE con la matrícula (sin sesión).
  bool _isPublic(String method, String path) {
    final m = method.toUpperCase();
    if (m == 'POST' &&
        (path == '/usuarios' || path == '/auth/login' || path == '/auth/reset')) {
      return true;
    }
    if (m != 'GET') return false;
    return path.startsWith('/rnc/') ||
        path.startsWith('/noticias') ||
        path.startsWith('/videos') ||
        path.startsWith('/foro/preguntas') ||
        path.startsWith('/catalogos') ||
        path.startsWith('/tasas');
  }

  Future<void> _onRequest(
      RequestOptions o, RequestInterceptorHandler h) async {
    final token = await SessionStorage.token();
    final usarMatricula =
        _isPublic(o.method, o.path) || token == null || token.isEmpty;
    // Sin prefijo "Bearer".
    o.headers['Authorization'] =
        usarMatricula ? AppConfig.matriculaCapitan : token;
    h.next(o);
  }

  void _onResponse(Response r, ResponseInterceptorHandler h) {
    final d = r.data;
    if (d is Map && d['ok'] == false) {
      h.reject(DioException(
        requestOptions: r.requestOptions,
        response: r,
        type: DioExceptionType.badResponse,
        error: ApiException(toS(d['error'], 'Error desconocido'),
            codigo: d['codigo']?.toString(), status: r.statusCode),
      ));
      return;
    }
    h.next(r);
  }

  Future<void> _onError(DioException e, ErrorInterceptorHandler h) async {
    if (e.error is ApiException) {
      h.next(e);
      return;
    }
    final status = e.response?.statusCode;
    dynamic data = e.response?.data;
    if (data is List<int>) {
      try {
        data = jsonDecode(utf8.decode(data));
      } catch (_) {}
    }
    String msg = 'No se pudo conectar con el servidor. Revisa tu conexión.';
    String? codigo;
    int? retry;
    if (data is Map) {
      msg = toS(data['error'] ?? data['mensaje'], msg);
      codigo = data['codigo']?.toString();
      if (data['reintentar_en'] != null) retry = toI(data['reintentar_en']);
    } else if (status != null) {
      msg = 'Error del servidor ($status).';
    }

    var handled = false;
    if (status == 401 && e.requestOptions.path != '/auth/login') {
      handled = true;
      await SessionStorage.clear();
      AuthEvents.onUnauthorized?.call();
      msg = msg.isEmpty ? 'Sesión expirada. Inicia sesión de nuevo.' : msg;
    } else if (status == 429) {
      handled = true;
      retry ??= int.tryParse(e.response?.headers.value('retry-after') ?? '');
      msg = retry != null
          ? 'Límite de velocidad alcanzado. Espera $retry segundos.'
          : 'Límite de velocidad alcanzado. Espera unos segundos.';
      _showRateLimit(retry);
    }

    h.next(DioException(
      requestOptions: e.requestOptions,
      response: e.response,
      type: e.type,
      error: ApiException(msg,
          codigo: codigo, status: status, retryAfter: retry, handled: handled),
    ));
  }

  void _showRateLimit(int? secs) {
    final ctx = navigatorKey.currentState?.overlay?.context;
    if (ctx == null || _rateDialogOpen) return;
    _rateDialogOpen = true;
    showDialog<void>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: const Text('Límite de velocidad alcanzado'),
        content: Text(secs != null
            ? 'Debes esperar $secs segundos antes de volver a intentar.'
            : 'Espera unos segundos antes de volver a intentar.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(c).pop(),
              child: const Text('Entendido')),
        ],
      ),
    ).whenComplete(() => _rateDialogOpen = false);
  }

  Future<Map<String, dynamic>> _send(Future<Response<dynamic>> Function() f) async {
    try {
      final r = await f();
      final d = r.data;
      if (d is Map) return Map<String, dynamic>.from(d);
      return <String, dynamic>{'ok': true};
    } on DioException catch (e) {
      throw e.error is ApiException
          ? e.error as ApiException
          : ApiException(e.message ?? 'Error de red');
    }
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get(path, queryParameters: query));

  Future<Map<String, dynamic>> post(String path, {Object? data}) =>
      _send(() => dio.post(path, data: data));

  Future<Map<String, dynamic>> put(String path, {Object? data}) =>
      _send(() => dio.put(path, data: data));

  Future<Map<String, dynamic>> delete(String path) =>
      _send(() => dio.delete(path));

  Future<Map<String, dynamic>> upload(String path, FormData form) =>
      _send(() => dio.post(path, data: form));

  Future<Uint8List> bytes(String path) async {
    try {
      final r = await dio.get<List<int>>(path,
          options: Options(responseType: ResponseType.bytes));
      return Uint8List.fromList(r.data ?? <int>[]);
    } on DioException catch (e) {
      throw e.error is ApiException
          ? e.error as ApiException
          : ApiException(e.message ?? 'Error de red');
    }
  }
}
