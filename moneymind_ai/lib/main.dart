import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymind_ai/app.dart';
import 'package:moneymind_ai/features/auth/auth_provider.dart';
import 'package:moneymind_ai/features/auth/screens/login_screen.dart';

void main() {
  runApp(const ProviderScope(child: MoneyMindApp()));
}

class MoneyMindApp extends ConsumerWidget {
  const MoneyMindApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final isGuest = ref.watch(guestModeProvider);

    return MaterialApp(
      title: 'MoneyMind AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101411),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9BE564),
          brightness: Brightness.dark,
          surface: const Color(0xFF191F1A),
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF101411),
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: authState.when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, __) => const LoginScreen(),
        data: (isLoggedIn) =>
            (isLoggedIn || isGuest) ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }
}
