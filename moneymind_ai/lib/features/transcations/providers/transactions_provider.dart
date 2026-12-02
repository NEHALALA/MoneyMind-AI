
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:moneymind_ai/features/auth/auth_provider.dart';
import 'package:moneymind_ai/features/transcations/models/money_transcation.dart';
import 'package:moneymind_ai/features/transcations/services/transaction_api.dart';
import 'package:moneymind_ai/features/transcations/services/local_transaction_storage.dart';

final transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, List<MoneyTransaction>>(
  TransactionsNotifier.new,
);

class TransactionsNotifier extends AsyncNotifier<List<MoneyTransaction>> {
  late TransactionApi _api;
  late LocalTransactionStorage _localStorage;

  bool _isGuest = false;

  @override
  @override
Future<List<MoneyTransaction>> build() async {
  _isGuest = ref.watch(guestModeProvider);

  if (_isGuest) {
    _localStorage = LocalTransactionStorage();
    return _localStorage.getTransactions();
  }

  final isLoggedIn =
      ref.watch(authProvider).asData?.value ?? false;

  if (!isLoggedIn) {
    return [];
  }

  _api = ref.watch(transactionApiProvider);
  return _api.getTransactions();
}
  Future<void> addTransaction(MoneyTransaction transaction) async {
    if (_isGuest) {
      final current = state.asData?.value ?? <MoneyTransaction>[];
      final updated = [transaction, ...current];

      await _localStorage.saveTransactions(updated);
      state = AsyncData(updated);
      return;
    }

    final created = await _api.createTransaction(transaction);
    final current = state.asData?.value ?? <MoneyTransaction>[];

    state = AsyncData([created, ...current]);
  }

  Future<void> updateTransaction(MoneyTransaction transaction) async {
    if (_isGuest) {
      final current = state.asData?.value ?? <MoneyTransaction>[];

      final updated = current.map((item) {
        return item.id == transaction.id ? transaction : item;
      }).toList();

      await _localStorage.saveTransactions(updated);
      state = AsyncData(updated);
      return;
    }

    final updated = await _api.updateTransaction(transaction);
    final current = state.asData?.value ?? <MoneyTransaction>[];

    state = AsyncData([
      for (final item in current)
        if (item.id == updated.id) updated else item,
    ]);
  }

  Future<void> deleteTransaction(String id) async {
    if (_isGuest) {
      final current = state.asData?.value ?? <MoneyTransaction>[];

      final updated = current
          .where((transaction) => transaction.id != id)
          .toList();

      await _localStorage.saveTransactions(updated);
      state = AsyncData(updated);
      return;
    }

    await _api.deleteTransaction(id);

    final current = state.asData?.value ?? <MoneyTransaction>[];

    state = AsyncData(
      current.where((transaction) => transaction.id != id).toList(),
    );
  }

  Future<void> refreshTransactions() async {
    state = const AsyncLoading();

    if (_isGuest) {
      state = await AsyncValue.guard(
        () => _localStorage.getTransactions(),
      );
      return;
    }

    state = await AsyncValue.guard(
      () => _api.getTransactions(),
    );
  }
}
