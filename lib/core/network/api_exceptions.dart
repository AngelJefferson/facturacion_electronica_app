class ApiException implements Exception {
  final String message;
  final String? codigo;
  final int? status;
  final int? retryAfter;

  /// true si el interceptor ya mostró el aviso al usuario (401 / 429).
  final bool handled;

  ApiException(this.message,
      {this.codigo, this.status, this.retryAfter, this.handled = false});

  bool get isRateLimit => status == 429;
  bool get isUnauthorized => status == 401;

  @override
  String toString() => message;
}
