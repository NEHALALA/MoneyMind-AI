
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:moneymind_ai/features/ai/screens/ai_chat_screen.dart';
import 'package:moneymind_ai/features/analytics/presentation/analytics_screen.dart';
import 'package:moneymind_ai/features/dashboard/dashboard_screen.dart';
import 'package:moneymind_ai/features/transcations/presentation/transactions_screen.dart';
import 'package:moneymind_ai/features/auth/auth_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  
  int selectedIndex = 0;

  Future<void> _logout() async {
    final isGuest = ref.read(guestModeProvider);
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isGuest ? 'Exit Guest Mode' : 'Logout'),
        content: Text(
  isGuest
      ? 'Are you sure you want to exit Guest Mode?'
      : 'Are you sure you want to logout?',
),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:Text(isGuest ? 'Exit Guest Mode' : 'Logout')
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await ref.read(authProvider.notifier).logout();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logout failed. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = ref.watch(guestModeProvider);
    final pages = [
      DashboardScreen(),
      TransactionsScreen(),
      AiChatScreen(),
      AnalyticsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('MoneyMind AI'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (context) => [
               PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 10),
                    Text(isGuest ? 'Exit Guest Mode' : 'Logout')
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_rounded),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_rounded),
            label: 'AI Coach',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_rounded),
            label: 'Analytics',
          ),
        ],
      ),
    );
  }
}
