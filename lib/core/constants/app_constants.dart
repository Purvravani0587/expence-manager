class AppConstants {
  static const String appName = 'ExpenseIQ';
  static const String currencySymbol = '₹';

  static const List<String> expenseCategories = [
    'Food & Dining',
    'Shopping',
    'Transport',
    'Entertainment',
    'Health',
    'Education',
    'Bills & Utilities',
    'Travel',
    'Groceries',
    'Personal Care',
    'Gifts',
    'Investment',
    'Other',
  ];

  static const List<String> incomeCategories = [
    'Salary',
    'Freelance',
    'Business',
    'Investment Returns',
    'Rental',
    'Gift',
    'Bonus',
    'Other',
  ];

  static const Map<String, String> categoryIcons = {
    'Food & Dining': '🍔',
    'Shopping': '🛍️',
    'Transport': '🚗',
    'Entertainment': '🎬',
    'Health': '💊',
    'Education': '📚',
    'Bills & Utilities': '💡',
    'Travel': '✈️',
    'Groceries': '🛒',
    'Personal Care': '💆',
    'Gifts': '🎁',
    'Investment': '📈',
    'Other': '💰',
    'Salary': '💼',
    'Freelance': '💻',
    'Business': '🏢',
    'Investment Returns': '📊',
    'Rental': '🏠',
    'Gift': '🎀',
    'Bonus': '🎯',
  };

  static const List<Map<String, dynamic>> walletPresets = [
    {'name': 'Cash', 'icon': '💵', 'color': 0xFF4CAF50},
    {'name': 'Bank Account', 'icon': '🏦', 'color': 0xFF2196F3},
    {'name': 'Credit Card', 'icon': '💳', 'color': 0xFFE91E63},
    {'name': 'Savings', 'icon': '🐷', 'color': 0xFFFF9800},
    {'name': 'Investment', 'icon': '📈', 'color': 0xFF9C27B0},
  ];
}
