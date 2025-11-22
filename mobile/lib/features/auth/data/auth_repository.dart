import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/exceptions.dart';
import '../models/user.dart';

class AuthRepository {
  AuthRepository._();
  static final instance = AuthRepository._();

  final Dio _dio = DioClient.instance.dio;
  final _storage = FlutterSecureStorage(); // no const

  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';

  Future<void> login(String username, String password) async {
    try {
      final res = await _dio.post('/auth/token/', data: {
        'username': username,
        'password': password,
      });
      final data = res.data as Map<String, dynamic>;
      final access =
          (data['access'] ?? data['token'] ?? data['accessToken']) as String?;
      final refresh = (data['refresh'] ?? data['refreshToken']) as String?;
      if (access == null || refresh == null) {
        throw ApiException('Invalid token response');
      }
      await _storage.write(key: _kAccess, value: access);
      await _storage.write(key: _kRefresh, value: refresh);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final msg =
          (e.response?.data is Map && e.response!.data['detail'] != null)
              ? e.response!.data['detail'].toString()
              : (e.message ?? 'Network error');
      throw ApiException(msg, statusCode: code);
    }
  }

  Future<UserMe> fetchMe() async {
    final res = await _dio.get('/auth/me/'); // adjust if different
    return UserMe.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  /// Refresh access token using saved refresh token.
  /// Returns the new access token (and updates storage).
  Future<String> refresh() async {
    final refresh = await _storage.read(key: _kRefresh);
    if (refresh == null || refresh.isEmpty) {
      throw ApiException('No refresh token saved');
    }
    try {
      final res =
          await _dio.post('/auth/token/refresh/', data: {'refresh': refresh});
      final data = res.data as Map<String, dynamic>;
      final access =
          (data['access'] ?? data['token'] ?? data['accessToken']) as String?;
      final newRefresh = (data['refresh'] ?? data['refreshToken']) as String?;
      if (access == null || access.isEmpty) {
        throw ApiException('Invalid refresh response');
      }
      await _storage.write(key: _kAccess, value: access);
      if (newRefresh != null && newRefresh.isNotEmpty) {
        await _storage.write(key: _kRefresh, value: newRefresh);
      }
      return access;
    } on DioException catch (e) {
      await logout(); // clear tokens so app can route to login
      final code = e.response?.statusCode;
      final msg =
          (e.response?.data is Map && e.response!.data['detail'] != null)
              ? e.response!.data['detail'].toString()
              : (e.message ?? 'Network error');
      throw ApiException(msg, statusCode: code);
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);
  }

  Future<bool> hasToken() async {
    final t = await _storage.read(key: _kAccess);
    return t != null && t.isNotEmpty;
  }

  Future<String?> readAccessToken() => _storage.read(key: _kAccess);
  Future<String?> readRefreshToken() => _storage.read(key: _kRefresh);

  Future<void> register({
    required String username,
    required String email,
    required String password,
    required String role, // "buyer" or "owner"
  }) async {
    try {
      final res = await _dio.post('/auth/register/', data: {
        'username': username,
        'email': email,
        'password': password,
        'role': role,
      });
      // If your backend returns tokens on register:
      if (res.data is Map) {
        final m = Map<String, dynamic>.from(res.data as Map);
        final access =
            (m['access'] ?? m['token'] ?? m['accessToken']) as String?;
        final refresh = (m['refresh'] ?? m['refreshToken']) as String?;
        if (access != null && refresh != null) {
          await _storage.write(key: _kAccess, value: access);
          await _storage.write(key: _kRefresh, value: refresh);
        }
      }
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final msg =
          (e.response?.data is Map && e.response!.data['detail'] != null)
              ? e.response!.data['detail'].toString()
              : (e.message ?? 'Network error');
      throw ApiException(msg, statusCode: code);
    }
  }
}
