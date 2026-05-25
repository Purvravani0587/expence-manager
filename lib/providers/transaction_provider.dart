import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/wallet_repository.dart';

class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _repo;
  final WalletRepository _walletRepo;
  final _uuid = const Uuid();

  List<TransactionModel> _transactions = [];
  String _searchQuery = '';
  String? _filterCategory;
  TransactionType? _filterType;
  DateTime _selectedMonth = DateTime.now();

  TransactionProvider(this._repo, this._walletRepo) {
    _load();
  }

  List<TransactionModel> get transactions => _transactions;
  String get searchQuery => _searchQuery;
  String? get filterCategory => _filterCategory;
  TransactionType? get filterType => _filterType;
  DateTime get selectedMonth => _selectedMonth;

  List<TransactionModel> get filteredTransactions {
    var list = _transactions;
    if (_searchQuery.isNotEmpty) {
      list = _repo.search(_searchQuery);
    }
    if (_filterCategory != null) {
      list = list.where((t) => t.category == _filterCategory).toList();
    }
    if (_filterType != null) {
      list = list.where((t) => t.type == _filterType).toList();
    }
    return list;
  }

  List<TransactionModel> get monthlyTransactions {
    return _repo.getByMonth(_selectedMonth.month, _selectedMonth.year);
  }

  double get totalIncome => _repo.getTotalIncome(
        month: _selectedMonth.month,
        year: _selectedMonth.year,
      );

  double get totalExpense => _repo.getTotalExpense(
        month: _selectedMonth.month,
        year: _selectedMonth.year,
      );

  double get balance => totalIncome - totalExpense;

  Map<String, double> get expenseByCategory => _repo.getExpenseByCategory(
        month: _selectedMonth.month,
        year: _selectedMonth.year,
      );

  Map<DateTime, double> get dailyExpenses => _repo.getDailyExpenses(7);

  List<Map<String, dynamic>> get monthlyTotals => _repo.getMonthlyTotals(6);

  void _load() {
    _transactions = _repo.getAll();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterCategory(String? category) {
    _filterCategory = category;
    notifyListeners();
  }

  void setFilterType(TransactionType? type) {
    _filterType = type;
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = month;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _filterCategory = null;
    _filterType = null;
    notifyListeners();
  }

  Future<void> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    required String category,
    required DateTime date,
    String? note,
    required String walletId,
  }) async {
    final transaction = TransactionModel(
      id: _uuid.v4(),
      title: title,
      amount: amount,
      type: type,
      category: category,
      date: date,
      note: note,
      walletId: walletId,
    );
    await _repo.add(transaction);

    // Update wallet balance
    final delta = type == TransactionType.income ? amount : -amount;
    await _walletRepo.updateBalance(walletId, delta);

    _load();
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    final old = _repo.getAll().firstWhere((t) => t.id == transaction.id);

    // Reverse old effect on wallet
    final oldDelta = old.type == TransactionType.income ? -old.amount : old.amount;
    await _walletRepo.updateBalance(old.walletId, oldDelta);

    // Apply new effect
    final newDelta = transaction.type == TransactionType.income
        ? transaction.amount
        : -transaction.amount;
    await _walletRepo.updateBalance(transaction.walletId, newDelta);

    await _repo.update(transaction);
    _load();
  }

  Future<void> deleteTransaction(String id) async {
    final transaction = _repo.getAll().firstWhere((t) => t.id == id);
    final delta = transaction.type == TransactionType.income
        ? -transaction.amount
        : transaction.amount;
    await _walletRepo.updateBalance(transaction.walletId, delta);
    await _repo.delete(id);
    _load();
  }
}
