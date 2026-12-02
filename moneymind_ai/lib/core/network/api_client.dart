
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage();
});

// Callback registered by the authentication provider.
final unauthorizedCallbackProvider =
    StateProvider<Future<void> Function()?>((ref) => null);

final dioProvider = Provider<Dio>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: 'http://127.0.0.1:8000',
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 120),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await tokenStorage.getToken();

        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }

        handler.next(options);
      },

      onError: (error, handler) async {
        final isUnauthorized = error.response?.statusCode == 401;

        final path = error.requestOptions.path;

        // Don't log out for incorrect login credentials
        // or during initial session validation.
        final isAuthEndpoint = path == '/auth/login' ||
            path == '/auth/register' ||
            path == '/auth/me';

        if (isUnauthorized && !isAuthEndpoint) {
          final callback = ref.read(unauthorizedCallbackProvider);

          if (callback != null) {
            await callback();
          }
        }

        handler.next(error);
      },
    ),
  );

  return dio;
});
