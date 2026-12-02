
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymind_ai/features/transcations/providers/transactions_provider.dart';

class WeeklySpendingCard extends ConsumerWidget {
  const WeeklySpendingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsProvider);

    return transactionsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, stackTrace) => Center(
        child: Text(
          'Error loading transactions: $error',
          style: const TextStyle(color: Colors.white70),
        ),
      ),
      data: (transactions) {
        final now = DateTime.now();

        final amounts = List<double>.generate(7, (index) {
          final day = DateTime(
            now.year,
            now.month,
            now.day,
          ).subtract(Duration(days: 6 - index));

          return transactions
              .where(
                (t) =>
                    !t.isIncome &&
                    t.date.year == day.year &&
                    t.date.month == day.month &&
                    t.date.day == day.day,
              )
              .fold<double>(0, (sum, t) => sum + t.amount);
        });

        final maxAmount = amounts.fold<double>(
          0,
          (maxValue, value) =>
              value > maxValue ? value : maxValue,
        );

        const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF191F1A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daily expenses · Last 7 days',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 115,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (index) {
                    final double ratio = maxAmount == 0
                        ? 0.06
                        : (amounts[index] / maxAmount)
                            .clamp(0.06, 1.0)
                            .toDouble();

                    final day = DateTime(
                      now.year,
                      now.month,
                      now.day,
                    ).subtract(Duration(days: 6 - index));

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: ratio,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: index == 6
                                          ? const Color(0xFF9BE564)
                                          : const Color(0xFF506A4D),
                                      borderRadius:
                                          BorderRadius.circular(7),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              days[day.weekday - 1],
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
