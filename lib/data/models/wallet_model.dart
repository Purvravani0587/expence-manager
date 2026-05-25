import 'package:hive/hive.dart';

part 'wallet_model.g.dart';

@HiveType(typeId: 2)
class WalletModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  double balance;

  @HiveField(3)
  String icon;

  @HiveField(4)
  int colorValue;

  @HiveField(5)
  bool isDefault;

  WalletModel({
    required this.id,
    required this.name,
    required this.balance,
    required this.icon,
    required this.colorValue,
    this.isDefault = false,
  });

  WalletModel copyWith({
    String? id,
    String? name,
    double? balance,
    String? icon,
    int? colorValue,
    bool? isDefault,
  }) {
    return WalletModel(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      icon: icon ?? this.icon,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
