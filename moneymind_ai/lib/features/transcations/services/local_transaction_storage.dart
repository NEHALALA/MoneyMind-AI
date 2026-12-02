
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:moneymind_ai/features/transcations/models/money_transcation.dart';

class LocalTransactionStorage {
  static const String _storageKey = 'moneymind_guest_transactions_v1';

  Future<List<MoneyTransaction>> getTransactions() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.getString(_storageKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    final List<dynamic> decodedData = jsonDecode(savedData);

    return decodedData.map((item) {
      return MoneyTransaction.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<void> saveTransactions(
    List<MoneyTransaction> transactions,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final encodedData = jsonEncode(
      transactions.map((transaction) => transaction.toJson()).toList(),
    );

    await prefs.setString(_storageKey, encodedData);
  }

  Future<void> clearTransactions() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_storageKey);
  }
}
