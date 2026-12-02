
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymind_ai/features/transcations/models/money_transcation.dart';
import '../providers/transactions_provider.dart';

const Color _background = Color(0xFF101411);
const Color _surface = Color(0xFF1A201B);
const Color _surfaceLight = Color(0xFF252D26);
const Color _accent = Color(0xFF9BE564);
const Color _incomeColor = Color(0xFF9BE564);
const Color _expenseColor = Color(0xFFFF8A80);
const Color _muted = Color(0xFF9AA69B);

final NumberFormat _transactionCurrency = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() =>
      _TransactionsScreenState();
}

class _TransactionsScreenState
    extends ConsumerState<TransactionsScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String _selectedType = 'All';
  String _selectedCategory = 'All';
  DateTimeRange? _dateRange;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MoneyTransaction> _filterTransactions(
    List<MoneyTransaction> transactions,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    return transactions.where((transaction) {
      final matchesType = switch (_selectedType) {
        'Income' => transaction.isIncome,
        'Expenses' => !transaction.isIncome,
        _ => true,
      };

      final matchesCategory = _selectedCategory == 'All' ||
          transaction.category == _selectedCategory;

      final matchesSearch =
          transaction.title.toLowerCase().contains(query) ||
          transaction.category.toLowerCase().contains(query);

      final matchesDate = _dateRange == null ||
          (!transaction.date.isBefore(
                DateTime(
                  _dateRange!.start.year,
                  _dateRange!.start.month,
                  _dateRange!.start.day,
                ),
              ) &&
              transaction.date.isBefore(
                DateTime(
                  _dateRange!.end.year,
                  _dateRange!.end.month,
                  _dateRange!.end.day + 1,
                ),
              ));

      return matchesType &&
          matchesCategory &&
          matchesSearch &&
          matchesDate;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> _selectDateRange() async {
    final now = DateTime.now();

    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _dateRange,
      helpText: 'Filter transactions by date',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _accent,
              onPrimary: Colors.black,
              surface: _surface,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (result != null && mounted) {
      setState(() => _dateRange = result);
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedType = 'All';
      _selectedCategory = 'All';
      _dateRange = null;
      _searchController.clear();
    });
  }

  Future<void> _deleteTransaction(
    MoneyTransaction transaction,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: const Text(
          'Delete transaction?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Delete "${transaction.title}" permanently?',
          style: const TextStyle(color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: _muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: _expenseColor),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(transactionsProvider.notifier)
          .deleteTransaction(transaction.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction deleted')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete transaction: $error')),
      );
    }
  }

  Future<void> _editTransaction(
    MoneyTransaction transaction,
  ) async {
    final result = await showModalBottomSheet<MoneyTransaction>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditTransactionSheet(
        transaction: transaction,
      ),
    );

    if (result == null || !mounted) return;

    try {
      await ref
          .read(transactionsProvider.notifier)
          .updateTransaction(result);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction updated')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update transaction: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsProvider);
    

    return Scaffold(
       floatingActionButton: FloatingActionButton(
    onPressed: _addTransaction,
    backgroundColor: _accent,
    foregroundColor: _background,
    tooltip: 'Add transaction',
    child: const Icon(Icons.add_rounded, size: 30),
  ),
      backgroundColor: _background,
      body: SafeArea(
        child: transactionsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: _accent),
          ),
          error: (error, stackTrace) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 44,
                    color: _expenseColor,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Could not load transactions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () =>
                        ref.invalidate(transactionsProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (transactions) => _buildContent(transactions),
        ),
      ),
    
    
    );


  }

Future<void> _addTransaction() async {
  final result = await showModalBottomSheet<MoneyTransaction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddTransactionSheet(),
  );

  if (result == null || !mounted) return;

  try {
    await ref
        .read(transactionsProvider.notifier)
        .addTransaction(result);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaction added successfully')),
    );
  } catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not add transaction: $error')),
    );
  }
}


  Widget _buildContent(List<MoneyTransaction> transactions) {
    final filtered = _filterTransactions(transactions);

    final income = filtered
        .where((t) => t.isIncome)
        .fold<double>(0, (sum, t) => sum + t.amount);

    final expenses = filtered
        .where((t) => !t.isIncome)
        .fold<double>(0, (sum, t) => sum + t.amount);

    final categories = transactions
        .map((t) => t.category)
        .where((category) => category.trim().isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final hasFilters = _selectedType != 'All' ||
        _selectedCategory != 'All' ||
        _dateRange != null ||
        _searchController.text.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Transactions',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Manage your money activity',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.receipt_long_rounded,
                    color: _accent,
                    size: 30,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Search field.
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search transactions...',
                  hintStyle: const TextStyle(color: _muted),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _muted,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: _muted,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: _surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Type filters.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'Income', 'Expenses'].map((type) {
                    final selected = _selectedType == type;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(type),
                        selected: selected,
                        onSelected: (_) {
                          setState(() => _selectedType = type);
                        },
                        selectedColor: _accent,
                        backgroundColor: _surface,
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide.none,
                        showCheckmark: false,
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 12),

              // Category and date filters.
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: categories.contains(_selectedCategory) ||
                                  _selectedCategory == 'All'
                              ? _selectedCategory
                              : 'All',
                          isExpanded: true,
                          dropdownColor: _surface,
                          iconEnabledColor: _accent,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: 'All',
                              child: Text('All categories'),
                            ),
                            ...categories.map(
                              (category) => DropdownMenuItem(
                                value: category,
                                child: Text(
                                  category,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedCategory = value);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: 'Choose date range',
                    onPressed: _selectDateRange,
                    style: IconButton.styleFrom(
                      backgroundColor: _surface,
                      foregroundColor: _accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_month_rounded),
                  ),
                  if (hasFilters)
                    IconButton(
                      tooltip: 'Clear filters',
                      onPressed: _clearFilters,
                      style: IconButton.styleFrom(
                        foregroundColor: _expenseColor,
                      ),
                      icon: const Icon(Icons.filter_alt_off_rounded),
                    ),
                ],
              ),

              if (_dateRange != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${DateFormat('d MMM yyyy').format(_dateRange!.start)}'
                  ' – ${DateFormat('d MMM yyyy').format(_dateRange!.end)}',
                  style: const TextStyle(
                    color: _accent,
                    fontSize: 12,
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Summary for the currently filtered list.
              Row(
                children: [
                  Expanded(
                    child: _SmallSummaryCard(
                      title: 'Income',
                      amount: income,
                      color: _incomeColor,
                      icon: Icons.south_west_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SmallSummaryCard(
                      title: 'Expenses',
                      amount: expenses,
                      color: _expenseColor,
                      icon: Icons.north_east_rounded,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'All activity',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${filtered.length} records',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        Expanded(
          child: filtered.isEmpty
              ? _EmptyTransactions(
                  hasFilters: hasFilters,
                  onClear: _clearFilters,
                )
              : RefreshIndicator(
                  color: _accent,
                  backgroundColor: _surface,
                  onRefresh: () async {
                    // Rebuild the provider and reload persisted transactions.
                     await ref
      .read(transactionsProvider.notifier)
      .refreshTransactions();
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final transaction = filtered[index];

                      return _TransactionCard(
                        transaction: transaction,
                        onEdit: () => _editTransaction(transaction),
                        onDelete: () => _deleteTransaction(transaction),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

// ============================================================
// SUMMARY CARD
// ============================================================

class _SmallSummaryCard extends StatelessWidget {
  const _SmallSummaryCard({
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String title;
  final double amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 17),
              const SizedBox(width: 7),
              Text(
                title,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _transactionCurrency.format(amount),
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TRANSACTION CARD
// ============================================================

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.transaction,
    required this.onEdit,
    required this.onDelete,
  });

  final MoneyTransaction transaction;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData get _icon {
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

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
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
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${transaction.category} • '
                  '${DateFormat('d MMM yyyy').format(transaction.date)}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  transaction.isIncome ? 'Income' : 'Expense',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${transaction.isIncome ? '+' : '−'}'
                '${_transactionCurrency.format(transaction.amount)}',
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ActionIcon(
                    icon: Icons.edit_outlined,
                    color: _accent,
                    tooltip: 'Edit',
                    onTap: onEdit,
                  ),
                  const SizedBox(width: 5),
                  _ActionIcon(
                    icon: Icons.delete_outline_rounded,
                    color: _expenseColor,
                    tooltip: 'Delete',
                    onTap: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
  
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      constraints: const BoxConstraints(
        minWidth: 32,
        minHeight: 32,
      ),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: color, size: 19),
    );
  }
}

// ============================================================
// EMPTY STATE
// ============================================================

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions({
    required this.hasFilters,
    required this.onClear,
  });

  final bool hasFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(28),
      children: [
        const SizedBox(height: 40),
        const Icon(
          Icons.receipt_long_rounded,
          color: _muted,
          size: 55,
        ),
        const SizedBox(height: 18),
        Text(
          hasFilters ? 'No matching transactions' : 'No transactions yet',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          hasFilters
              ? 'Try changing your search or filters.'
              : 'Add your first transaction to see it here.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _muted,
            fontSize: 13,
          ),
        ),
        if (hasFilters) ...[
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: onClear,
              child: const Text(
                'Clear filters',
                style: TextStyle(color: _accent),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ============================================================
// EDIT TRANSACTION SHEET
// ============================================================

class _EditTransactionSheet extends StatefulWidget {
  const _EditTransactionSheet({
    required this.transaction,
  });

  final MoneyTransaction transaction;

  @override
  State<_EditTransactionSheet> createState() =>
      _EditTransactionSheetState();
}

class _EditTransactionSheetState extends State<_EditTransactionSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;

  late String _category;
  late bool _isIncome;
  late DateTime _date;

  final List<String> _categories = const [
    'Salary',
    'Freelance',
    'Food',
    'Groceries',
    'Transport',
    'Bills',
    'Shopping',
    'Health',
    'Entertainment',
    'Education',
    'Travel',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(
      text: widget.transaction.title,
    );
    _amountController = TextEditingController(
      text: widget.transaction.amount.toStringAsFixed(2),
    );

    _category = widget.transaction.category;
    _isIncome = widget.transaction.isIncome;
    _date = widget.transaction.date;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: _accent,
            onPrimary: Colors.black,
            surface: _surface,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  void _save() {
    final title = _titleController.text.trim();
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);

    if (title.isEmpty) {
      _showError('Please enter a transaction title.');
      return;
    }

    if (amount == null || !amount.isFinite || amount <= 0) {
      _showError('Please enter a valid amount greater than zero.');
      return;
    }

    final updated = widget.transaction.copyWith(
      title: title,
      amount: amount,
      category: _category,
      date: _date,
      isIncome: _isIncome,
    );

    Navigator.of(context).pop(updated);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        decoration: const BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Edit transaction',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Transaction title',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('e.g. Grocery shopping'),
              ),

              const SizedBox(height: 16),

              const Text(
                'Amount (₹)',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Enter amount'),
              ),

              const SizedBox(height: 16),

              const Text(
                'Transaction type',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _TypeButton(
                      label: 'Expense',
                      selected: !_isIncome,
                      color: _expenseColor,
                      onTap: () => setState(() => _isIncome = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TypeButton(
                      label: 'Income',
                      selected: _isIncome,
                      color: _incomeColor,
                      onTap: () => setState(() => _isIncome = true),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              const Text(
                'Category',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _categories.contains(_category) ? _category : 'Other',
                dropdownColor: _surface,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Select category'),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _category = value);
                  }
                },
              ),

              const SizedBox(height: 16),

              const Text(
                'Date',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text(DateFormat('d MMMM yyyy').format(_date)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: _surfaceLight),
                    padding: const EdgeInsets.all(15),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    'Save changes',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _muted),
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  const _TypeButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected
            ? color.withValues(alpha: 0.12)
            : _surface,
        foregroundColor: selected ? color : _muted,
        side: BorderSide(
          color: selected ? color : _surfaceLight,
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
// AI COACH PLACEHOLDER

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MoneyMind AI Coach')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 60,
                color: Color(0xFF9BE564),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your personal AI money coach',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Soon, you will get personalized spending insights '
                'based on your transaction history.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 20),
              const Chip(
                avatar: Icon(Icons.lock_outline, size: 16),
                label: Text('AI integration coming next'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}



class _AddTransactionSheet extends StatefulWidget {
  const _AddTransactionSheet({super.key});

  @override
  State<_AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<_AddTransactionSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  String _category = 'Food';
  bool _isIncome = false;
  DateTime _date = DateTime.now();

  final List<String> _categories = const [
    'Salary',
    'Freelance',
    'Food',
    'Groceries',
    'Transport',
    'Bills',
    'Shopping',
    'Health',
    'Entertainment',
    'Education',
    'Travel',
    'Other',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: _accent,
            onPrimary: Colors.black,
            surface: _surface,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  void _save() {
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());

    if (title.isEmpty) {
      _showError('Please enter a transaction title.');
      return;
    }

    if (amount == null || !amount.isFinite || amount <= 0) {
      _showError('Enter an amount greater than zero.');
      return;
    }

    final transaction = MoneyTransaction(
      id: 'temp-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      category: _category,
      amount: amount,
      date: _date,
      isIncome: _isIncome,
    );

    Navigator.of(context).pop(transaction);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        decoration: const BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Add transaction',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Transaction title',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration('e.g. Grocery shopping'),
              ),

              const SizedBox(height: 16),
              const Text(
                'Amount (₹)',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(color: Colors.white),
                decoration: _decoration('Enter amount'),
              ),

              const SizedBox(height: 16),
              const Text(
                'Transaction type',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _TypeButton(
                      label: 'Expense',
                      selected: !_isIncome,
                      color: _expenseColor,
                      onTap: () => setState(() => _isIncome = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TypeButton(
                      label: 'Income',
                      selected: _isIncome,
                      color: _incomeColor,
                      onTap: () => setState(() => _isIncome = true),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              const Text(
                'Category',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _category,
                dropdownColor: _surface,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration('Select category'),
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _category = value);
                  }
                },
              ),

              const SizedBox(height: 16),
              const Text(
                'Date',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text(DateFormat('d MMMM yyyy').format(_date)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: _surfaceLight),
                    padding: const EdgeInsets.all(15),
                  ),
                ),
              ),

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    'Add transaction',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _muted),
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }
}
