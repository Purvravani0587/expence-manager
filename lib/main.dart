import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/models/budget_model.dart';
import 'data/models/transaction_model.dart';
import 'data/models/wallet_model.dart';
import 'data/repositories/budget_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'data/repositories/wallet_repository.dart';
import 'providers/budget_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/wallet_provider.dart';
import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize Hive
  await Hive.initFlutter();

  // Register adapters
  Hive.registerAdapter(TransactionTypeAdapter());
  Hive.registerAdapter(TransactionModelAdapter());
  Hive.registerAdapter(WalletModelAdapter());
  Hive.registerAdapter(BudgetModelAdapter());

  // Open boxes
  await TransactionRepository.init();
  await WalletRepository.init();
  await BudgetRepository.init();

  // Create repositories
  final txRepo = TransactionRepository();
  final walletRepo = WalletRepository();
  final budgetRepo = BudgetRepository();

  // Seed default wallet if none exists
  if (walletRepo.getAll().isEmpty) {
    await walletRepo.add(
      WalletModel(
        id: 'default_wallet',
        name: 'Cash',
        balance: 0,
        icon: '💵',
        colorValue: 0xFF4CAF50,
        isDefault: true,
      ),
    );
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider(walletRepo)),
        ChangeNotifierProvider(
          create: (_) => TransactionProvider(txRepo, walletRepo),
        ),
        ChangeNotifierProvider(
          create: (_) => BudgetProvider(budgetRepo, txRepo),
        ),
      ],
      child: const ExpenseManagerApp(),
    ),
  );
}

class ExpenseManagerApp extends StatelessWidget {
  const ExpenseManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'ExpenseIQ',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: themeProvider.themeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}
