
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:moneymind_ai/features/transcations/models/money_transcation.dart';

const Color _cardBackground = Color(0xFF1A201B);
const Color _mutedText = Color(0xFF9AA69B);
const Color _accentGreen = Color(0xFF9BE564);

final NumberFormat _moneyFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

class CategorySpendingChart extends StatelessWidget {
  const CategorySpendingChart({
    super.key,
    required this.transactions,
  });

  final List<MoneyTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final expenses = transactions.where((transaction) {
      return !transaction.isIncome &&
          transaction.date.year == now.year &&
          transaction.date.month == now.month;
    });

    final Map<String, double> categoryTotals = {};

    for (final transaction in expenses) {
      final category = transaction.category.trim().isEmpty
          ? 'Other'
          : transaction.category.trim();

      categoryTotals.update(
        category,
        (amount) => amount + transaction.amount,
        ifAbsent: () => transaction.amount,
      );
    }

    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = sortedCategories.fold<double>(
      0,
      (sum, entry) => sum + entry.value,
    );

    final colors = <Color>[
      _accentGreen,
      const Color(0xFF69B7A3),
      const Color(0xFFFF8A80),
      const Color(0xFFFFC76A),
      const Color(0xFF9A8CFF),
      const Color(0xFF67B7F7),
      const Color(0xFFE78AC3),
      const Color(0xFFB8C0CC),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Spending by category',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Where your money goes this month',
            style: TextStyle(
              color: _mutedText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
          if (total <= 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.pie_chart_outline_rounded,
                      size: 42,
                      color: _mutedText,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No expenses recorded this month',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _mutedText),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 190,
              child: PieChart(
                PieChartData(
                  centerSpaceRadius: 54,
                  sectionsSpace: 4,
                  sections: [
                    for (int i = 0; i < sortedCategories.length; i++)
                      PieChartSectionData(
                        value: sortedCategories[i].value,
                        color: colors[i % colors.length],
                        radius: 28,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Column(
                children: [
                  const Text(
                    'TOTAL SPENT',
                    style: TextStyle(
                      color: _mutedText,
                      fontSize: 10,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _moneyFormat.format(total),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            for (int i = 0; i < sortedCategories.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: colors[i % colors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        sortedCategories[i].key,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '${(sortedCategories[i].value / total * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: _mutedText,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _moneyFormat.format(sortedCategories[i].value),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
