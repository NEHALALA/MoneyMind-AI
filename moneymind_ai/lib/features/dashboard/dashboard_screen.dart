import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymind_ai/features/ai/screens/ai_coach_screen.dart';
import 'package:moneymind_ai/features/dashboard/widgets/category_chart.dart';
import 'package:moneymind_ai/features/transcations/models/money_transcation.dart';
import 'package:moneymind_ai/features/transcations/providers/transactions_provider.dart';

const Color _background = Color(0xFF101411);
const Color _surface = Color(0xFF1A201B);
const Color _surfaceLight = Color(0xFF252D26);
const Color _accent = Color(0xFF9BE564);
const Color _incomeColor = Color(0xFF9BE564);
const Color _expenseColor = Color(0xFFFF8A80);
const Color _muted = Color(0xFF9AA69B);

final NumberFormat _currencyFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

final NumberFormat _compactCurrencyFormat = NumberFormat.compactCurrency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

// ============================================================
// DASHBOARD SCREEN
// ============================================================

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsProvider);

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: transactionsAsync.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(color: _accent)),
          error: (error, stackTrace) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 48,
                    color: _expenseColor,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Could not load your transactions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Please try loading your data again.',
                    style: TextStyle(color: _muted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(transactionsProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (transactions) => _DashboardContent(transactions: transactions),
        ),
      ),
    );
  }
}

// ============================================================
// DASHBOARD CONTENT
// ============================================================

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.transactions});

  final List<MoneyTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    // Current month's totals.
    // All-time totals.
    final totalIncome = transactions
        .where((transaction) => transaction.isIncome)
        .fold<double>(0, (sum, transaction) => sum + transaction.amount);

    final totalExpenses = transactions
        .where((transaction) => !transaction.isIncome)
        .fold<double>(0, (sum, transaction) => sum + transaction.amount);

    // Current month's totals.
    final monthlyTransactions = transactions.where((transaction) {
      return transaction.date.year == now.year &&
          transaction.date.month == now.month;
    }).toList();

    final income = monthlyTransactions
        .where((transaction) => transaction.isIncome)
        .fold<double>(0, (sum, transaction) => sum + transaction.amount);

    final expenses = monthlyTransactions
        .where((transaction) => !transaction.isIncome)
        .fold<double>(0, (sum, transaction) => sum + transaction.amount);

    // This is net cash flow, not necessarily the bank account balance.
    final balance = totalIncome - totalExpenses;

    final recentTransactions = [...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    final lastSevenDays = List.generate(
      7,
      (index) => DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: 6 - index)),
    );

    final dailyExpenses = lastSevenDays.map((day) {
      return transactions
          .where((transaction) {
            return !transaction.isIncome &&
                transaction.date.year == day.year &&
                transaction.date.month == day.month &&
                transaction.date.day == day.day;
          })
          .fold<double>(0, (sum, transaction) => sum + transaction.amount);
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isWide ? 28 : 20,
            vertical: 18,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 28),

                  _buildGreeting(now),
                  const SizedBox(height: 22),

                  // Balance card.
                  _BalanceCard(
                    balance: balance,
                    income: totalIncome,
                    expenses: totalExpenses,
                  ),
                  const SizedBox(height: 24),

                  const _SectionHeading(
                    title: 'Monthly overview',
                    subtitle: 'Your income and spending at a glance',
                  ),

                  const SizedBox(height: 14),

                  // Income and expenses.
                  if (isWide)
                    Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            title: 'Income',
                            amount: income,
                            icon: Icons.south_west_rounded,
                            color: _incomeColor,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _MetricCard(
                            title: 'Expenses',
                            amount: expenses,
                            icon: Icons.north_east_rounded,
                            color: _expenseColor,
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            title: 'Income',
                            amount: income,
                            icon: Icons.south_west_rounded,
                            color: _incomeColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricCard(
                            title: 'Expenses',
                            amount: expenses,
                            icon: Icons.north_east_rounded,
                            color: _expenseColor,
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 28),

                  const _SectionHeading(
                    title: 'Spending activity',
                    subtitle: 'Your expenses over the last 7 days',
                  ),

                  const SizedBox(height: 14),

                  _WeeklySpendingCard(
                    days: lastSevenDays,
                    dailyExpenses: dailyExpenses,
                  ),

                  const SizedBox(height: 24),

                  CategorySpendingChart(transactions: transactions),

                  const SizedBox(height: 28),

                  _buildRecentHeader(context, recentTransactions),

                  const SizedBox(height: 14),

                  if (recentTransactions.isEmpty)
                    const _EmptyTransactions()
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.05),
                        ),
                      ),
                      child: Column(
                        children: [
                          for (
                            int i = 0;
                            i < recentTransactions.length.clamp(0, 5);
                            i++
                          )
                            _TransactionTile(
                              transaction: recentTransactions[i],
                              showDivider:
                                  i < recentTransactions.length.clamp(0, 5) - 1,
                            ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  _AiCoachCard(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AiCoachScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 46,
          width: 46,
          decoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.account_balance_wallet_rounded,
            color: _accent,
            size: 25,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MoneyMind',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'PERSONAL FINANCE',
                style: TextStyle(
                  color: _muted,
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Notifications will be added later.'),
              ),
            );
          },
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: Colors.white,
          ),
          style: IconButton.styleFrom(
            backgroundColor: _surface,
            padding: const EdgeInsets.all(12),
          ),
        ),
      ],
    );
  }

  Widget _buildGreeting(DateTime now) {
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
        ? 'Good afternoon'
        : 'Good evening';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(greeting, style: const TextStyle(color: _muted, fontSize: 14)),
        const SizedBox(height: 5),
        const Text(
          'Your money, in focus.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          DateFormat('MMMM yyyy').format(now),
          style: const TextStyle(
            color: _accent,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildRecentHeader(
    BuildContext context,
    List<MoneyTransaction> recentTransactions,
  ) {
    return Row(
      children: [
        const Expanded(
          child: _SectionHeading(
            title: 'Recent transactions',
            subtitle: 'Keep track of where it goes',
          ),
        ),
        TextButton(
          onPressed: () {
            // Connect this action to your Activity tab if needed.
          },
          child: const Text(
            'Latest',
            style: TextStyle(color: _accent, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// BALANCE CARD
// ============================================================

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.income,
    required this.expenses,
  });

  final double balance;
  final double income;
  final double expenses;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF293C2A), Color(0xFF19271D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: _accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_rounded,
                color: _accent,
                size: 19,
              ),
              const SizedBox(width: 8),
              const Text(
                'Monthly net balance',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const Spacer(),
              Icon(
                Icons.trending_up_rounded,
                color: balance >= 0 ? _accent : _expenseColor,
                size: 22,
              ),
            ],
          ),
          const SizedBox(height: 18),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _currencyFormat.format(balance),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.2,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            balance >= 0
                ? 'You have a positive balance this month.'
                : 'Your expenses are higher than your income.',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 24),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _BalanceDetail(
                  label: 'Income',
                  amount: income,
                  icon: Icons.arrow_downward_rounded,
                  color: _accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BalanceDetail(
                  label: 'Expenses',
                  amount: expenses,
                  icon: Icons.arrow_upward_rounded,
                  color: _expenseColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceDetail extends StatelessWidget {
  const _BalanceDetail({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String label;
  final double amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _currencyFormat.format(amount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// INCOME / EXPENSE METRIC CARDS
// ============================================================

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String title;
  final double amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Icon(
                Icons.more_horiz_rounded,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(title, style: const TextStyle(color: _muted, fontSize: 13)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _currencyFormat.format(amount),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This month',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// WEEKLY SPENDING CHART
// ============================================================

class _WeeklySpendingCard extends StatelessWidget {
  const _WeeklySpendingCard({required this.days, required this.dailyExpenses});

  final List<DateTime> days;
  final List<double> dailyExpenses;

  @override
  Widget build(BuildContext context) {
    final total = dailyExpenses.fold<double>(0, (sum, amount) => sum + amount);

    final highest = dailyExpenses.isEmpty
        ? 0.0
        : dailyExpenses.reduce((a, b) => a > b ? a : b);

    final maxY = highest <= 0 ? 1000.0 : highest * 1.25;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Last 7 days',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                _compactCurrencyFormat.format(total),
                style: const TextStyle(
                  color: _accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Daily expense breakdown',
            style: TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 165,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.white.withValues(alpha: 0.06),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();

                        if (index < 0 || index >= days.length) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: const EdgeInsets.only(top: 9),
                          child: Text(
                            DateFormat('E').format(days[index]),
                            style: const TextStyle(color: _muted, fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(days.length, (index) {
                  final amount = dailyExpenses[index];

                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: amount,
                        width: 15,
                        borderRadius: BorderRadius.circular(5),
                        color: amount == highest && highest > 0
                            ? _accent
                            : _accent.withValues(alpha: 0.35),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxY,
                          color: Colors.white.withValues(alpha: 0.025),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// RECENT TRANSACTION TILE
// ============================================================

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
    required this.showDivider,
  });

  final MoneyTransaction transaction;
  final bool showDivider;

  IconData get _categoryIcon {
    switch (transaction.category.toLowerCase()) {
      case 'salary':
      case 'freelance':
      case 'business':
        return Icons.account_balance_wallet_rounded;
      case 'food':
      case 'groceries':
        return Icons.restaurant_rounded;
      case 'transport':
      case 'travel':
        return Icons.directions_car_rounded;
      case 'bills':
        return Icons.receipt_long_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'health':
        return Icons.favorite_rounded;
      case 'entertainment':
        return Icons.movie_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = transaction.isIncome ? _incomeColor : _expenseColor;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(_categoryIcon, color: color, size: 21),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${transaction.category} • '
                      '${DateFormat('d MMM').format(transaction.date)}',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${transaction.isIncome ? '+' : '−'}'
                '${_currencyFormat.format(transaction.amount)}',
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Divider(
              height: 1,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// EMPTY STATE
// ============================================================

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        children: [
          Icon(Icons.receipt_long_rounded, color: _muted, size: 42),
          SizedBox(height: 12),
          Text(
            'No transactions yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Add your first transaction to see your finances here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SECTION HEADING
// ============================================================

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
      ],
    );
  }
}

// ============================================================
// AI COACH PLACEHOLDER
// ============================================================

class _AiCoachCard extends StatelessWidget {
  const _AiCoachCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF202B23),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _accent.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: _accent,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your AI Money Coach',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Discover spending patterns and smarter ways to save.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: _accent,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
