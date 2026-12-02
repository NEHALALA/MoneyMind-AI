
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymind_ai/features/transcations/providers/transactions_provider.dart';


class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  String money(double value) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncTransactions = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: asyncTransactions.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => const Center(
          child: Text('Unable to load analytics'),
        ),
        data: (transactions) {
          final expenses = transactions
              .where((t) => !t.isIncome)
              .toList();

          final totalExpenses = expenses.fold<double>(
            0,
            (sum, t) => sum + t.amount,
          );

          final totalIncome = transactions
              .where((t) => t.isIncome)
              .fold<double>(0, (sum, t) => sum + t.amount);

          final categories = <String, double>{};

          for (final transaction in expenses) {
            categories.update(
              transaction.category,
              (value) => value + transaction.amount,
              ifAbsent: () => transaction.amount,
            );
          }

          final entries = categories.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _metric(
                'Total income',
                money(totalIncome),
                const Color(0xFF9BE564),
              ),
              const SizedBox(height: 12),
              _metric(
                'Total expenses',
                money(totalExpenses),
                const Color(0xFFFF9A8B),
              ),
              const SizedBox(height: 24),
              const Text(
                'Spending by category',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              if (entries.isEmpty)
                const Text('Add expenses to see your analytics.')
              else
                SizedBox(
                  height: 230,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 45,
                      sections: List.generate(entries.length, (index) {
                        final entry = entries[index];
                        final colors = [
                          const Color(0xFF9BE564),
                          const Color(0xFF72B7F2),
                          const Color(0xFFFFB86B),
                          const Color(0xFFC5A3FF),
                          const Color(0xFFFF9A8B),
                        ];

                        return PieChartSectionData(
                          value: entry.value,
                          color: colors[index % colors.length],
                          radius: 60,
                          title: totalExpenses == 0
                              ? ''
                              : '${(entry.value / totalExpenses * 100).round()}%',
                          titleStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.black,
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              ...entries.map(
                (entry) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.key),
                  trailing: Text(
                    money(entry.value),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _metric(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF191F1A),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
