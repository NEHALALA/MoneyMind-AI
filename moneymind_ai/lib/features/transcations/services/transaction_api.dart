
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymind_ai/core/network/api_client.dart';
import 'package:moneymind_ai/features/transcations/models/money_transcation.dart';

final transactionApiProvider = Provider<TransactionApi>((ref) {
  return TransactionApi(ref.watch(dioProvider));
});

class TransactionApi {
  final Dio _dio;

  TransactionApi(this._dio);

Future<List<MoneyTransaction>> getTransactions() async {
  try {
    final response = await _dio.get('/transactions/');

    final data = response.data as List<dynamic>;

    return data.map((item) {
      return MoneyTransaction.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  } on DioException catch (error) {
    debugPrint(
      'Transaction API status: ${error.response?.statusCode}',
    );
    debugPrint(
      'Transaction API error: ${error.response?.data}',
    );
    rethrow;
  }
}

  // Future<List<MoneyTransaction>> getTransactions() async {
  //   final response = await _dio.get('/transactions/');

  //   final data = response.data as List<dynamic>;

  //   return data.map((item) {
  //     return MoneyTransaction.fromJson(
  //       Map<String, dynamic>.from(item as Map),
  //     );
  //   }).toList();
  // }

  Future<MoneyTransaction> createTransaction(
    MoneyTransaction transaction,
  ) async {
    final response = await _dio.post(
      '/transactions/',
      data: transaction.toJson()..remove('id'),
    );

    return MoneyTransaction.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<MoneyTransaction> updateTransaction(
    MoneyTransaction transaction,
  ) async {
    final response = await _dio.put(
      '/transactions/${transaction.id}',
      data: transaction.toJson()..remove('id'),
    );

    return MoneyTransaction.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<void> deleteTransaction(String id) async {
    await _dio.delete('/transactions/$id');
  }
}
