import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/config/app_config.dart';
import 'package:unicgp/core/network/api_exception.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/session/session_store.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    config: ref.watch(appConfigProvider),
    sessionStore: ref.watch(sessionStoreProvider),
  );
  ref.onDispose(client.dispose);
  return client;
});

typedef ResponseParser<T> = T Function(dynamic data);
typedef _Request = Future<Response<dynamic>> Function(String? token);

class ApiClient {
  ApiClient({
    required AppConfig config,
    required SessionStore sessionStore,
    Dio? dio,
    Dio? refreshDio,
  })  : _sessionStore = sessionStore,
        _dio = dio ?? Dio(),
        _refreshDio = refreshDio ?? Dio() {
    final options = BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    );
    _dio.options = options;
    _refreshDio.options = options.copyWith();
  }

  final Dio _dio;
  final Dio _refreshDio;
  final SessionStore _sessionStore;
  Future<AuthSession?>? _refreshFuture;

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    ResponseParser<T>? parse,
    bool authenticated = true,
  }) {
    return _send(
      (token) => _dio.get<dynamic>(
        path,
        queryParameters: cleanParameters(queryParameters),
        options: _options(token, authenticated),
      ),
      parse,
      authenticated,
    );
  }

  Future<T> post<T>(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    ResponseParser<T>? parse,
    bool authenticated = true,
  }) {
    return _send(
      (token) => _dio.post<dynamic>(
        path,
        data: cleanParameters(data),
        queryParameters: cleanParameters(queryParameters),
        options: _options(token, authenticated),
      ),
      parse,
      authenticated,
    );
  }

  Options _options(String? token, bool authenticated) {
    return Options(
      headers: {
        if (authenticated && token != null) 'Authorization': 'Bearer $token',
      },
    );
  }

  Future<T> _send<T>(
    _Request request,
    ResponseParser<T>? parse,
    bool authenticated,
  ) async {
    try {
      final response = await request(_sessionStore.session?.accessToken);
      return _unwrap<T>(response, parse);
    } on Object catch (error) {
      if (!authenticated || !_isUnauthorized(error)) {
        throw _mapError(error);
      }
    }

    final refreshed = await _refresh();
    if (refreshed == null) {
      throw const ApiException(ApiErrorKind.unauthorized, '登录已失效，请重新登录');
    }
    try {
      final response = await request(refreshed.accessToken);
      return _unwrap<T>(response, parse);
    } on Object catch (error) {
      if (_isUnauthorized(error)) {
        await _sessionStore.clear();
      }
      throw _mapError(error);
    }
  }

  T _unwrap<T>(Response<dynamic> response, ResponseParser<T>? parse) {
    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw const ApiException(ApiErrorKind.server, '服务返回了无法识别的数据');
    }
    final code = body['code'];
    if (code == 0) {
      try {
        final data = body['data'];
        return parse == null ? data as T : parse(data);
      } on FormatException catch (error) {
        throw ApiException(ApiErrorKind.parsing, '数据格式不完整', cause: error);
      } on TypeError catch (error) {
        throw ApiException(ApiErrorKind.parsing, '数据格式与预期不一致', cause: error);
      }
    }
    final message = body['msg']?.toString();
    if (code == 401 || response.statusCode == 401) {
      throw const _UnauthorizedResponse();
    }
    throw ApiException(
      ApiErrorKind.business,
      message?.isNotEmpty == true ? message! : '请求未能完成',
      code: code is num ? code.toInt() : null,
    );
  }

  bool _isUnauthorized(Object error) {
    if (error is _UnauthorizedResponse) return true;
    if (error is ApiException && error.kind == ApiErrorKind.unauthorized) {
      return true;
    }
    return error is DioException && error.response?.statusCode == 401;
  }

  Future<AuthSession?> _refresh() {
    final active = _refreshFuture;
    if (active != null) return active;
    final future = _performRefresh();
    _refreshFuture = future;
    return future.whenComplete(() {
      if (identical(_refreshFuture, future)) _refreshFuture = null;
    });
  }

  Future<AuthSession?> _performRefresh() async {
    final refreshToken = _sessionStore.session?.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      await _sessionStore.clear();
      return null;
    }
    try {
      final response = await _refreshDio.post<dynamic>(
        '/app-api/member/auth/refresh-token',
        queryParameters: {'refreshToken': refreshToken},
      );
      final session = _unwrap<AuthSession>(
        response,
        (data) => AuthSession.fromJson(data as Map<String, dynamic>),
      );
      await _sessionStore.save(session);
      return session;
    } on Object {
      await _sessionStore.clear();
      return null;
    } finally {
      _refreshFuture = null;
    }
  }

  ApiException _mapError(Object error) {
    if (error is ApiException) return error;
    if (error is _UnauthorizedResponse ||
        (error is DioException && error.response?.statusCode == 401)) {
      return const ApiException(ApiErrorKind.unauthorized, '登录已失效，请重新登录');
    }
    if (error is DioException) {
      const timeoutTypes = {
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      };
      if (timeoutTypes.contains(error.type)) {
        return ApiException(ApiErrorKind.timeout, '连接超时，请稍后重试', cause: error);
      }
      if (error.type == DioExceptionType.badResponse) {
        return ApiException(ApiErrorKind.server, '服务暂时不可用，请稍后重试', cause: error);
      }
      return ApiException(ApiErrorKind.network, '网络连接失败，请检查网络', cause: error);
    }
    return ApiException(ApiErrorKind.server, '请求未能完成', cause: error);
  }

  static Map<String, dynamic>? cleanParameters(Map<String, dynamic>? source) {
    if (source == null) return null;
    return Map<String, dynamic>.fromEntries(
      source.entries.where(
        (entry) => entry.value != null && entry.value != '',
      ),
    );
  }

  void dispose() {
    _dio.close();
    _refreshDio.close();
  }
}

class _UnauthorizedResponse implements Exception {
  const _UnauthorizedResponse();
}
