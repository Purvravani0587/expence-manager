import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  static const String _boxName = 'transactions';

  Box<TransactionModel> get _box => Hive.box<TransactionModel>(_boxName);

  static Future<void> init() async {
    await Hive.openBox<TransactionModel>(_boxName);
  }

  List<TransactionModel> getAll() {
    return _box.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<TransactionModel> getByWallet(String walletId) {
    return _box.values
        .where((t) => t.walletId == walletId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<TransactionModel> getByMonth(int month, int year) {
    return _box.values
        .where((t) => t.date.month == month && t.date.year == year)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<TransactionModel> getByCategory(String category) {
    return _box.values
        .where((t) => t.category == category)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<TransactionModel> search(String query) {
    final q = query.toLowerCase();
    return _box.values
        .where((t) =>
            t.title.toLowerCase().contains(q) ||
            t.category.toLowerCase().contains(q) ||
            (t.note?.toLowerCase().contains(q) ?? false))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> add(TransactionModel transaction) async {
    await _box.put(transaction.id, transaction);
  }

  Future<void> update(TransactionModel transaction) async {
    await _box.put(transaction.id, transaction);
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  double getTotalIncome({int? month, int? year}) {
    var transactions = _box.values.where((t) => t.type == TransactionType.income);
    if (month != null && year != null) {
      transactions = transactions.where((t) => t.date.month == month && t.date.year == year);
    }
    return transactions.fold(0.0, (sum, t) => sum + t.amount);
  }

  double getTotalExpense({int? month, int? year}) {
    var transactions = _box.values.where((t) => t.type == TransactionType.expense);
    if (month != null && year != null) {
      transactions = transactions.where((t) => t.date.month == month && t.date.year == year);
    }
    return transactions.fold(0.0, (sum, t) => sum + t.amount);
  }

  Map<String, double> getExpenseByCategory({int? month, int? year}) {
    var transactions = _box.values.where((t) => t.type == TransactionType.expense);
    if (month != null && year != null) {
      transactions = transactions.where((t) => t.date.month == month && t.date.year == year);
    }
    final Map<String, double> result = {};
    for (final t in transactions) {
      result[t.category] = (result[t.category] ?? 0) + t.amount;
    }
    return result;
  }

  /// Returns daily totals for the last [days] days
  Map<DateTime, double> getDailyExpenses(int days) {
    final now = DateTime.now();
    final Map<DateTime, double> result = {};
    for (int i = days - 1; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day - i);
      result[day] = 0;
    }
    for (final t in _box.values.where((t) => t.type == TransactionType.expense)) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      if (result.containsKey(day)) {
        result[day] = (result[day] ?? 0) + t.amount;
      }
    }
    return result;
  }

  /// Monthly totals for the last [months] months
  List<Map<String, dynamic>> getMonthlyTotals(int months) {
    final now = DateTime.now();
    final List<Map<String, dynamic>> result = [];
    for (int i = months - 1; i >= 0; i--) {
      int month = now.month - i;
      int year = now.year;
      while (month <= 0) {
        month += 12;
        year -= 1;
      }
      final income = getTotalIncome(month: month, year: year);
      final expense = getTotalExpense(month: month, year: year);
      result.add({'month': month, 'year': year, 'income': income, 'expense': expense});
    }
    return result;
  }
}
