import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/storage/auth_storage.dart';

void main() {
  test('does NOT force-logout when /auth/refresh fails with 5xx server error', () async {
    final storage = _InMemoryAuthStorage(
      accessToken: 'expired-access',
      refreshToken: 'valid-refresh',
      userId: 'user-1',
    );
    var unauthorizedCalled = false;

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/api'));
    dio.httpClientAdapter = _FakeAdapter((options) async {
      if (options.path == '/auth/refresh') {
        return ResponseBody.fromString('{"message":"Server error"}', 503);
      }
      return ResponseBody.fromString('{"message":"Unauthorized"}', 401);
    });

    final client = DioClient(
      storage,
      dio: dio,
      onUnauthorized: () async {
        unauthorizedCalled = true;
      },
    );

    await expectLater(
      client.dio.get<dynamic>('/users/me'),
      throwsA(isA<DioException>()),
    );
    expect(unauthorizedCalled, isFalse);
    expect(await storage.readRefreshToken(), equals('valid-refresh'));
  });

  test('force-logouts when /auth/refresh returns 401', () async {
    final storage = _InMemoryAuthStorage(
      accessToken: 'expired-access',
      refreshToken: 'revoked-refresh',
      userId: 'user-1',
    );
    var unauthorizedCalled = false;

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/api'));
    dio.httpClientAdapter = _FakeAdapter((options) async {
      return ResponseBody.fromString('{"message":"Unauthorized"}', 401);
    });

    final client = DioClient(
      storage,
      dio: dio,
      onUnauthorized: () async {
        unauthorizedCalled = true;
      },
    );

    await expectLater(
      client.dio.get<dynamic>('/users/me'),
      throwsA(isA<DioException>()),
    );
    expect(unauthorizedCalled, isTrue);
  });
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handler(options);
  }
}

class _InMemoryAuthStorage implements AuthStorage {
  _InMemoryAuthStorage({
    this.accessToken,
    this.refreshToken,
    this.userId,
  });

  String? accessToken;
  String? refreshToken;
  String? userId;

  @override
  Future<void> deleteAccessToken() async => accessToken = null;

  @override
  Future<void> deleteRefreshToken() async => refreshToken = null;

  @override
  Future<void> deleteUserId() async => userId = null;

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<String?> readUserId() async => userId;

  @override
  Future<void> saveAccessToken(String value) async => accessToken = value;

  @override
  Future<void> saveRefreshToken(String value) async => refreshToken = value;

  @override
  Future<void> saveUserId(String value) async => userId = value;
}
