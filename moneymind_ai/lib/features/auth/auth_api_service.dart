
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/token_storage.dart';

final authApiServiceProvider = Provider<AuthApiService>((ref) {
  return AuthApiService(
    ref.watch(dioProvider),
    ref.watch(tokenStorageProvider),
  );
});

class AuthApiService {
  AuthApiService(this._dio, this._tokenStorage);

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<void> register({
    required String email,
    required String password,
  }) async {
    await _dio.post(
      '/auth/register',
      data: {
        'email': email.trim(),
        'password': password,
      },
    );
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {
        'email': email.trim(),
        'password': password,
      },
    );

    final token = response.data?['access_token'];

    if (token is! String || token.isEmpty) {
      throw const FormatException(
        'The server did not return a valid access token.',
      );
    }

    await _tokenStorage.saveToken(token);
    // final isSaved = await _tokenStorage.hasToken();
    // print('JWT token saved successfully: $isSaved');
  }

  Future<void> logout() async {
    await _tokenStorage.deleteToken();
  }
  Future<bool> validateSession() async {
  try {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      return false;
    }

    await _dio.get(
      '/auth/me',
      options: Options(
        headers: {
          'Authorization': 'Bearer $token',
        },
      ),
    );

    return true;
  } on DioException catch (e) {
    if (e.response?.statusCode == 401) {
      await _tokenStorage.deleteToken();
      return false;
    }

    // Network/server errors should not silently delete a valid token.
    rethrow;
  }
}
}
