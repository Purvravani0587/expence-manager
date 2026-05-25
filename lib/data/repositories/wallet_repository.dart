import 'package:hive_flutter/hive_flutter.dart';
import '../models/wallet_model.dart';

class WalletRepository {
  static const String _boxName = 'wallets';

  Box<WalletModel> get _box => Hive.box<WalletModel>(_boxName);

  static Future<void> init() async {
    await Hive.openBox<WalletModel>(_boxName);
  }

  List<WalletModel> getAll() => _box.values.toList();

  WalletModel? getById(String id) => _box.get(id);

  WalletModel? getDefault() {
    try {
      return _box.values.firstWhere((w) => w.isDefault);
    } catch (_) {
      return _box.values.isNotEmpty ? _box.values.first : null;
    }
  }

  Future<void> add(WalletModel wallet) async {
    await _box.put(wallet.id, wallet);
  }

  Future<void> update(WalletModel wallet) async {
    await _box.put(wallet.id, wallet);
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> updateBalance(String id, double delta) async {
    final wallet = _box.get(id);
    if (wallet != null) {
      wallet.balance += delta;
      await wallet.save();
    }
  }

  double getTotalBalance() {
    return _box.values.fold(0.0, (sum, w) => sum + w.balance);
  }
}
