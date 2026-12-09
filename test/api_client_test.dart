import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/core/config/app_config.dart';
import 'package:unicgp/core/network/api_client.dart';
import 'package:unicgp/core/network/api_exception.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/session/session_storage.dart';
import 'package:unicgp/core/session/session_store.dart';

class MemorySessionStorage implements SessionStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> delete() async => value = null;
}

AuthSession session(String suffix) => AuthSession(
      userId: 1,
      accessToken: 'access-$suffix',
      refreshToken: 'refresh-$suffix',
      expiresAt: DateTime.utc(2026, 12, 3, 12),
    );

Response<dynamic> response(
  RequestOptions options,
  dynamic data, {
  int statusCode = 200,
}) {
  return Response<dynamic>(
    requestOptions: options,
    data: data,
    statusCode: statusCode,
  );
}

void main() {
  const config = AppConfig(
    environment: AppEnvironment.development,
    apiBaseUrl: 'http://localhost/api',
  );

  test('cleans empty parameters while preserving zero and false', () {
    expect(
      ApiClient.cleanParameters({
        'empty': '',
        'null': null,
        'zero': 0,
        'false': false,
        'value': 'ok',
      }),
      {'zero': 0, 'false': false, 'value': 'ok'},
    );
  });

  test('unwraps the backend envelope and preserves business errors', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path == '/ok') {
            handler.resolve(response(options, {'code': 0, 'data': 'done'}));
          } else {
            handler.resolve(
              response(options, {'code': 1001, 'msg': '业务未通过'}),
            );
          }
        },
      ),
    );
    final store = SessionStore(MemorySessionStorage());
    final client = ApiClient(
      config: config,
      sessionStore: store,
      dio: dio,
      refreshDio: Dio(),
    );

    expect(
      await client.get<String>('/ok', authenticated: false),
      'done',
    );
    expect(
      () => client.get<String>('/bad', authenticated: false),
      throwsA(
        isA<ApiException>()
            .having((error) => error.code, 'code', 1001)
            .having((error) => error.message, 'message', '业务未通过'),
      ),
    );

    client.dispose();
    store.dispose();
  });

  test('shares one refresh across concurrent unauthorized requests', () async {
    final store = SessionStore(MemorySessionStorage());
    await store.save(session('old'));
    final dio = Dio();
    final refreshDio = Dio();
    var refreshCount = 0;
    var oldTokenRequests = 0;
    var newTokenRequests = 0;

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final authorization = options.headers['Authorization'];
          if (authorization == 'Bearer access-old') {
            oldTokenRequests++;
            handler.resolve(
              response(options, {'code': 401, 'msg': 'expired'}),
            );
          } else if (authorization == 'Bearer access-new') {
            newTokenRequests++;
            handler.resolve(response(options, {'code': 0, 'data': 'ok'}));
          } else {
            handler.resolve(
              response(options, {'code': 401, 'msg': 'missing token'}),
            );
          }
        },
      ),
    );
    refreshDio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          refreshCount++;
          expect(options.queryParameters['refreshToken'], 'refresh-old');
          await Future<void>.delayed(const Duration(milliseconds: 40));
          handler.resolve(
            response(options, {'code': 0, 'data': session('new').toJson()}),
          );
        },
      ),
    );
    final client = ApiClient(
      config: config,
      sessionStore: store,
      dio: dio,
      refreshDio: refreshDio,
    );

    final results = await Future.wait([
      client.get<String>('/first'),
      client.get<String>('/second'),
    ]);

    expect(results, ['ok', 'ok']);
    expect(refreshCount, 1);
    expect(oldTokenRequests, 2);
    expect(newTokenRequests, 2);
    expect(store.session?.accessToken, 'access-new');

    client.dispose();
    store.dispose();
  });

  test('clears the session when refresh fails', () async {
    final store = SessionStore(MemorySessionStorage());
    await store.save(session('old'));
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            response(options, {'code': 401, 'msg': 'expired'}),
          ),
        ),
      );
    final refreshDio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            response(options, {'code': 500, 'msg': 'cannot refresh'}),
          ),
        ),
      );
    final client = ApiClient(
      config: config,
      sessionStore: store,
      dio: dio,
      refreshDio: refreshDio,
    );

    await expectLater(
      client.get<String>('/private'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiErrorKind.unauthorized,
        ),
      ),
    );
    expect(store.session, isNull);

    client.dispose();
    store.dispose();
  });
}
