enum ApiErrorKind { network, timeout, unauthorized, business, server, parsing }

class ApiException implements Exception {
  const ApiException(
    this.kind,
    this.message, {
    this.code,
    this.cause,
  });

  final ApiErrorKind kind;
  final String message;
  final int? code;
  final Object? cause;

  bool get isDriverNotFound => code == 1005004000;

  @override
  String toString() => 'ApiException($kind, $code, $message)';
}
