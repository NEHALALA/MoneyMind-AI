import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../core/network/api_client.dart';
import 'auth_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

final authProvider = AsyncNotifierProvider<AuthNotifier, bool>(
  AuthNotifier.new,
);
final guestModeProvider = StateProvider<bool>((ref) => false);

class AuthNotifier extends AsyncNotifier<bool> {
  @override

  Future<bool> build() async {
    ref.read(unauthorizedCallbackProvider.notifier).state = handleUnauthorized;
    final prefs = await SharedPreferences.getInstance();
    final isGuest = prefs.getBool('moneymind_guest_mode') ?? false;

    ref.read(guestModeProvider.notifier).state = isGuest;

    if (isGuest) {
      await ref.read(tokenStorageProvider).deleteToken();
      return false;
    }

    const installationKey = 'moneymind_installation_initialized';

    final isExistingInstallation = prefs.getBool(installationKey) ?? false;

    final tokenStorage = ref.read(tokenStorageProvider);

    // Fresh installation: clear any old iOS Keychain token.
    if (!isExistingInstallation) {
      await tokenStorage.deleteToken();

      await prefs.setBool(installationKey, true);

      return false;
    }

    // Existing installation: validate the saved JWT.
    final authService = ref.read(authApiServiceProvider);

    return await authService.validateSession();
  }

  Future<void> login({required String email, required String password}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref
          .read(authApiServiceProvider)
          .login(email: email, password: password);
      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool('moneymind_guest_mode', false);

      ref.read(guestModeProvider.notifier).state = false;

      return true;
    });
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    await ref
        .read(authApiServiceProvider)
        .register(email: email, password: password);
  }

  Future<void> logout() async {
  final prefs = await SharedPreferences.getInstance();

  final isGuest = ref.read(guestModeProvider);

  if (isGuest) {
    await prefs.setBool('moneymind_guest_mode', false);

    ref.read(guestModeProvider.notifier).state = false;

    state = const AsyncData(false);
    return;
  }

  await ref.read(authApiServiceProvider).logout();

  state = const AsyncData(false);
}
  Future<void> handleUnauthorized() async {
    await ref.read(tokenStorageProvider).deleteToken();
    state = const AsyncData(false);
  }

  Future<void> enterGuestMode() async {
    final prefs = await SharedPreferences.getInstance();

    // Remove any previously saved login token.
    await ref.read(tokenStorageProvider).deleteToken();

    await prefs.setBool('moneymind_guest_mode', true);

    ref.read(guestModeProvider.notifier).state = true;

    state = const AsyncData(false);
  }
}
