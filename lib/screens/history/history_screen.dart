import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/transaction_model.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/cards/transaction_card.dart';
import '../add_transaction/add_transaction_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        actions: [
          Consumer<TransactionProvider>(
            builder: (_, provider, __) => PopupMenuButton<String>(
              icon: const Icon(Icons.filter_list_rounded),
              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
              onSelected: (value) {
                if (value == 'all') {
                  provider.setFilterType(null);
                } else if (value == 'income') {
                  provider.setFilterType(TransactionType.income);
                } else if (value == 'expense') {
                  provider.setFilterType(TransactionType.expense);
                } else if (value == 'clear') {
                  provider.clearFilters();
                  _searchController.clear();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'all', child: Text('All')),
                const PopupMenuItem(value: 'income', child: Text('Income only')),
                const PopupMenuItem(value: 'expense', child: Text('Expense only')),
                const PopupMenuItem(value: 'clear', child: Text('Clear filters')),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (v) =>
                  context.read<TransactionProvider>().setSearchQuery(v),
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          context.read<TransactionProvider>().setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          // Transaction list
          Expanded(
            child: Consumer<TransactionProvider>(
              builder: (context, provider, _) {
                final transactions = provider.filteredTransactions;
                if (transactions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🔍', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        Text(
                          'No transactions found',
                          style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.black38,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Group by date
                final grouped = <String, List<TransactionModel>>{};
                for (final t in transactions) {
                  final key = _dateKey(t.date);
                  grouped.putIfAbsent(key, () => []).add(t);
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: grouped.length,
                  itemBuilder: (context, i) {
                    final dateKey = grouped.keys.elementAt(i);
                    final items = grouped[dateKey]!;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            dateKey,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white38 : Colors.black38,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        ...items.map(
                          (t) => TransactionCard(
                            transaction: t,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddTransactionScreen(existing: t),
                              ),
                            ),
                            onDelete: () => provider.deleteTransaction(t.id),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _dateKey(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) return 'TODAY';
    if (d == yesterday) return 'YESTERDAY';
    return '${date.day} ${_monthName(date.month)} ${date.year}'.toUpperCase();
  }

  String _monthName(int month) {
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
    ];
    return months[month - 1];
  }
}
