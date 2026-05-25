import 'package:hive_flutter/hive_flutter.dart';
import '../models/budget_model.dart';

class BudgetRepository {
  static const String _boxName = 'budgets';

  Box<BudgetModel> get _box => Hive.box<BudgetModel>(_boxName);

  static Future<void> init() async {
    await Hive.openBox<BudgetModel>(_boxName);
  }

  List<BudgetModel> getAll() => _box.values.toList();

  List<BudgetModel> getByMonth(int month, int year) {
    return _box.values
        .where((b) => b.month == month && b.year == year)
        .toList();
  }

  BudgetModel? getByCategory(String category, int month, int year) {
    try {
      return _box.values.firstWhere(
        (b) => b.category == category && b.month == month && b.year == year,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> add(BudgetModel budget) async {
    await _box.put(budget.id, budget);
  }

  Future<void> update(BudgetModel budget) async {
    await _box.put(budget.id, budget);
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
