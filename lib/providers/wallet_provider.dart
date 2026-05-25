import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/models/wallet_model.dart';
import '../data/repositories/wallet_repository.dart';

class WalletProvider extends ChangeNotifier {
  final WalletRepository _repo;
  final _uuid = const Uuid();

  List<WalletModel> _wallets = [];

  WalletProvider(this._repo) {
    _load();
  }

  List<WalletModel> get wallets => _wallets;
  double get totalBalance => _repo.getTotalBalance();

  WalletModel? get defaultWallet => _repo.getDefault();

  void _load() {
    _wallets = _repo.getAll();
    notifyListeners();
  }

  Future<void> addWallet({
    required String name,
    required double initialBalance,
    required String icon,
    required int colorValue,
    bool isDefault = false,
  }) async {
    if (isDefault) {
      // Remove default from others
      for (final w in _wallets) {
        if (w.isDefault) {
          w.isDefault = false;
          await _repo.update(w);
        }
      }
    }
    final wallet = WalletModel(
      id: _uuid.v4(),
      name: name,
      balance: initialBalance,
      icon: icon,
      colorValue: colorValue,
      isDefault: isDefault || _wallets.isEmpty,
    );
    await _repo.add(wallet);
    _load();
  }

  Future<void> updateWallet(WalletModel wallet) async {
    if (wallet.isDefault) {
      for (final w in _wallets) {
        if (w.id != wallet.id && w.isDefault) {
          w.isDefault = false;
          await _repo.update(w);
        }
      }
    }
    await _repo.update(wallet);
    _load();
  }

  Future<void> deleteWallet(String id) async {
    await _repo.delete(id);
    _load();
  }

  Future<void> setDefault(String id) async {
    for (final w in _wallets) {
      w.isDefault = w.id == id;
      await _repo.update(w);
    }
    _load();
  }
}
