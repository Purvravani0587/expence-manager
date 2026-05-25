import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/models/budget_model.dart';
import '../data/repositories/budget_repository.dart';
import '../data/repositories/transaction_repository.dart';

class BudgetProvider extends ChangeNotifier {
  final BudgetRepository _repo;
  final TransactionRepository _txRepo;
  final _uuid = const Uuid();

  List<BudgetModel> _budgets = [];
  DateTime _selectedMonth = DateTime.now();

  BudgetProvider(this._repo, this._txRepo) {
    _load();
  }

  List<BudgetModel> get budgets => _budgets;
  DateTime get selectedMonth => _selectedMonth;

  List<BudgetModel> get monthlyBudgets =>
      _repo.getByMonth(_selectedMonth.month, _selectedMonth.year);

  void _load() {
    _budgets = _repo.getAll();
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = month;
    notifyListeners();
  }

  double getSpent(String category) {
    final expenses = _txRepo.getExpenseByCategory(
      month: _selectedMonth.month,
      year: _selectedMonth.year,
    );
    return expenses[category] ?? 0;
  }

  double getProgress(BudgetModel budget) {
    if (budget.limit <= 0) return 0;
    return (getSpent(budget.category) / budget.limit).clamp(0.0, 1.0);
  }

  bool isOverBudget(BudgetModel budget) {
    return getSpent(budget.category) > budget.limit;
  }

  Future<void> addBudget({
    required String category,
    required double limit,
    required int month,
    required int year,
  }) async {
    // Check if budget already exists for this category/month/year
    final existing = _repo.getByCategory(category, month, year);
    if (existing != null) {
      existing.limit = limit;
      await _repo.update(existing);
    } else {
      final budget = BudgetModel(
        id: _uuid.v4(),
        category: category,
        limit: limit,
        month: month,
        year: year,
      );
      await _repo.add(budget);
    }
    _load();
  }

  Future<void> updateBudget(BudgetModel budget) async {
    await _repo.update(budget);
    _load();
  }

  Future<void> deleteBudget(String id) async {
    await _repo.delete(id);
    _load();
  }
}
