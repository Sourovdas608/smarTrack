import 'package:flutter/material.dart';

enum ExpenseCategory {
  food(
    key: 'food',
    label: 'Food & Dining',
    shortLabel: 'Food',
    icon: Icons.restaurant_rounded,
    color: Color(0xFFE07A5F),
  ),
  groceries(
    key: 'groceries',
    label: 'Groceries',
    shortLabel: 'Groceries',
    icon: Icons.local_grocery_store_rounded,
    color: Color(0xFF2A9D8F),
  ),
  transport(
    key: 'transport',
    label: 'Transport',
    shortLabel: 'Transport',
    icon: Icons.directions_bus_rounded,
    color: Color(0xFF3B82F6),
  ),
  shopping(
    key: 'shopping',
    label: 'Shopping',
    shortLabel: 'Shopping',
    icon: Icons.shopping_bag_rounded,
    color: Color(0xFF8B5CF6),
  ),
  bills(
    key: 'bills',
    label: 'Bills & Utilities',
    shortLabel: 'Bills',
    icon: Icons.receipt_long_rounded,
    color: Color(0xFFF59E0B),
  ),
  health(
    key: 'health',
    label: 'Health',
    shortLabel: 'Health',
    icon: Icons.favorite_rounded,
    color: Color(0xFFEF4444),
  ),
  entertainment(
    key: 'entertainment',
    label: 'Entertainment',
    shortLabel: 'Fun',
    icon: Icons.movie_rounded,
    color: Color(0xFFEC4899),
  ),
  education(
    key: 'education',
    label: 'Education',
    shortLabel: 'Education',
    icon: Icons.school_rounded,
    color: Color(0xFF0EA5E9),
  ),
  travel(
    key: 'travel',
    label: 'Travel',
    shortLabel: 'Travel',
    icon: Icons.flight_rounded,
    color: Color(0xFF14B8A6),
  ),
  other(
    key: 'other',
    label: 'Other',
    shortLabel: 'Other',
    icon: Icons.grid_view_rounded,
    color: Color(0xFF64748B),
  );

  const ExpenseCategory({
    required this.key,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.color,
  });

  final String key;
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color color;

  static ExpenseCategory fromKey(Object? raw) {
    final value = raw is String ? raw.trim() : '';
    for (final category in ExpenseCategory.values) {
      if (category.key == value) {
        return category;
      }
    }
    return ExpenseCategory.other;
  }
}

enum PaymentMethod {
  cash(
    key: 'cash',
    label: 'Cash',
    icon: Icons.payments_rounded,
  ),
  card(
    key: 'card',
    label: 'Card',
    icon: Icons.credit_card_rounded,
  ),
  mobilePay(
    key: 'mobilePay',
    label: 'Mobile Pay',
    icon: Icons.phone_android_rounded,
  ),
  bank(
    key: 'bank',
    label: 'Bank',
    icon: Icons.account_balance_rounded,
  );

  const PaymentMethod({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String key;
  final String label;
  final IconData icon;

  static PaymentMethod fromKey(Object? raw) {
    final value = raw is String ? raw.trim() : '';
    for (final method in PaymentMethod.values) {
      if (method.key == value) {
        return method;
      }
    }
    return PaymentMethod.card;
  }
}

class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.name,
    required this.decimals,
  });

  final String code;
  final String symbol;
  final String name;
  final int decimals;

  static const CurrencyOption usd = CurrencyOption(
    code: 'USD',
    symbol: r'$',
    name: 'US Dollar',
    decimals: 2,
  );

  static const List<CurrencyOption> all = [
    usd,
    CurrencyOption(
      code: 'EUR',
      symbol: '€',
      name: 'Euro',
      decimals: 2,
    ),
    CurrencyOption(
      code: 'GBP',
      symbol: '£',
      name: 'British Pound',
      decimals: 2,
    ),
    CurrencyOption(
      code: 'BDT',
      symbol: '৳',
      name: 'Bangladeshi Taka',
      decimals: 2,
    ),
    CurrencyOption(
      code: 'INR',
      symbol: '₹',
      name: 'Indian Rupee',
      decimals: 2,
    ),
    CurrencyOption(
      code: 'JPY',
      symbol: '¥',
      name: 'Japanese Yen',
      decimals: 0,
    ),
    CurrencyOption(
      code: 'CAD',
      symbol: r'CA$',
      name: 'Canadian Dollar',
      decimals: 2,
    ),
    CurrencyOption(
      code: 'AUD',
      symbol: r'A$',
      name: 'Australian Dollar',
      decimals: 2,
    ),
    CurrencyOption(
      code: 'SGD',
      symbol: r'S$',
      name: 'Singapore Dollar',
      decimals: 2,
    ),
    CurrencyOption(
      code: 'AED',
      symbol: 'AED ',
      name: 'UAE Dirham',
      decimals: 2,
    ),
  ];

  static CurrencyOption fromCode(Object? raw) {
    final code = raw is String ? raw.trim().toUpperCase() : '';
    for (final option in all) {
      if (option.code == code) {
        return option;
      }
    }
    return usd;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CurrencyOption &&
          other.code == code &&
          other.symbol == symbol &&
          other.name == name &&
          other.decimals == decimals;

  @override
  int get hashCode => Object.hash(code, symbol, name, decimals);
}

enum AppThemePreference {
  system(
    key: 'system',
    label: 'System',
    themeMode: ThemeMode.system,
  ),
  light(
    key: 'light',
    label: 'Light',
    themeMode: ThemeMode.light,
  ),
  dark(
    key: 'dark',
    label: 'Dark',
    themeMode: ThemeMode.dark,
  );

  const AppThemePreference({
    required this.key,
    required this.label,
    required this.themeMode,
  });

  final String key;
  final String label;
  final ThemeMode themeMode;

  static AppThemePreference fromKey(Object? raw) {
    final value = raw is String ? raw.trim() : '';
    for (final pref in AppThemePreference.values) {
      if (pref.key == value) {
        return pref;
      }
    }
    return AppThemePreference.system;
  }
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    required this.paymentMethod,
    this.note = '',
  });

  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;
  final PaymentMethod paymentMethod;
  final String note;

  Expense copyWith({
    String? id,
    String? title,
    double? amount,
    ExpenseCategory? category,
    DateTime? date,
    PaymentMethod? paymentMethod,
    String? note,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category.key,
        'date': date.toIso8601String(),
        'paymentMethod': paymentMethod.key,
        'note': note,
      };

  factory Expense.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is String ? rawId.trim() : '';
    if (id.isEmpty) {
      throw const FormatException('Expense "id" must be a non-empty string.');
    }

    final rawTitle = json['title'];
    final title = rawTitle is String ? rawTitle.trim() : '';
    if (title.isEmpty) {
      throw const FormatException(
        'Expense "title" must be a non-empty string.',
      );
    }

    final rawAmount = json['amount'];
    double? parsedAmount;
    if (rawAmount is num) {
      parsedAmount = rawAmount.toDouble();
    } else if (rawAmount is String) {
      parsedAmount = double.tryParse(rawAmount.trim());
    }
    if (parsedAmount == null || !parsedAmount.isFinite || parsedAmount < 0) {
      throw const FormatException(
        'Expense "amount" must be a finite number >= 0.',
      );
    }

    final rawDate = json['date'];
    final parsedDate = rawDate is String ? DateTime.tryParse(rawDate) : null;
    if (parsedDate == null) {
      throw const FormatException(
        'Expense "date" must be a valid ISO-8601 string.',
      );
    }

    final rawNote = json['note'];
    final note = rawNote is String ? rawNote : '';

    return Expense(
      id: id,
      title: title,
      amount: parsedAmount,
      category: ExpenseCategory.fromKey(json['category']),
      date: parsedDate,
      paymentMethod: PaymentMethod.fromKey(json['paymentMethod']),
      note: note,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Expense &&
          other.id == id &&
          other.title == title &&
          other.amount == amount &&
          other.category == category &&
          other.date == date &&
          other.paymentMethod == paymentMethod &&
          other.note == note;

  @override
  int get hashCode =>
      Object.hash(id, title, amount, category, date, paymentMethod, note);
}

class AppSettings {
  const AppSettings({
    this.currencyCode = 'USD',
    this.monthlyBudget = 1200.0,
    this.dailyBudget = 40.0,
    this.themeMode = AppThemePreference.system,
    this.sampleDataBannerVisible = false,
  });

  static const double defaultMonthlyBudget = 1200.0;
  static const double defaultDailyBudget = 40.0;

  final String currencyCode;
  final double monthlyBudget;
  final double dailyBudget;
  final AppThemePreference themeMode;
  final bool sampleDataBannerVisible;

  CurrencyOption get currency => CurrencyOption.fromCode(currencyCode);

  AppSettings copyWith({
    String? currencyCode,
    double? monthlyBudget,
    double? dailyBudget,
    AppThemePreference? themeMode,
    bool? sampleDataBannerVisible,
  }) {
    return AppSettings(
      currencyCode: currencyCode ?? this.currencyCode,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      dailyBudget: dailyBudget ?? this.dailyBudget,
      themeMode: themeMode ?? this.themeMode,
      sampleDataBannerVisible:
          sampleDataBannerVisible ?? this.sampleDataBannerVisible,
    );
  }

  Map<String, dynamic> toJson() => {
        'currencyCode': currency.code,
        'monthlyBudget': monthlyBudget,
        'dailyBudget': dailyBudget,
        'themeMode': themeMode.key,
        'sampleDataBannerVisible': sampleDataBannerVisible,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final currency = CurrencyOption.fromCode(json['currencyCode']);

    double parseBudget(Object? raw, double fallback) {
      double? value;
      if (raw is num) {
        value = raw.toDouble();
      } else if (raw is String) {
        value = double.tryParse(raw.trim());
      }
      if (value == null || !value.isFinite || value < 0) {
        return fallback;
      }
      return value;
    }

    final rawBanner = json['sampleDataBannerVisible'];
    final bannerVisible = rawBanner is bool ? rawBanner : false;

    return AppSettings(
      currencyCode: currency.code,
      monthlyBudget: parseBudget(json['monthlyBudget'], defaultMonthlyBudget),
      dailyBudget: parseBudget(json['dailyBudget'], defaultDailyBudget),
      themeMode: AppThemePreference.fromKey(json['themeMode']),
      sampleDataBannerVisible: bannerVisible,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          other.currencyCode == currencyCode &&
          other.monthlyBudget == monthlyBudget &&
          other.dailyBudget == dailyBudget &&
          other.themeMode == themeMode &&
          other.sampleDataBannerVisible == sampleDataBannerVisible;

  @override
  int get hashCode => Object.hash(
        currencyCode,
        monthlyBudget,
        dailyBudget,
        themeMode,
        sampleDataBannerVisible,
      );
}

class AppData {
  const AppData({
    this.version = currentSchemaVersion,
    required this.updatedAt,
    required this.settings,
    required this.expenses,
  });

  static const int currentSchemaVersion = 1;

  final int version;
  final DateTime updatedAt;
  final AppSettings settings;
  final List<Expense> expenses;

  Map<String, dynamic> toJson() => {
        'version': version,
        'updatedAt': updatedAt.toIso8601String(),
        'settings': settings.toJson(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
      };

  factory AppData.fromJson(Map<String, dynamic> json) {
    final rawVersion = json['version'];
    final version =
        rawVersion is int && rawVersion > 0 ? rawVersion : currentSchemaVersion;

    final rawUpdatedAt = json['updatedAt'];
    final updatedAt = (rawUpdatedAt is String
            ? DateTime.tryParse(rawUpdatedAt)
            : null) ??
        DateTime.now();

    final rawSettings = json['settings'];
    final settings = rawSettings is Map<String, dynamic>
        ? AppSettings.fromJson(rawSettings)
        : rawSettings is Map
            ? AppSettings.fromJson(Map<String, dynamic>.from(rawSettings))
            : const AppSettings();

    final rawExpenses = json['expenses'];
    final parsedExpenses = <Expense>[];
    if (rawExpenses != null) {
      if (rawExpenses is! List) {
        throw const FormatException('"expenses" must be a JSON array.');
      }
      for (final item in rawExpenses) {
        if (item is Map<String, dynamic>) {
          parsedExpenses.add(Expense.fromJson(item));
        } else if (item is Map) {
          parsedExpenses.add(Expense.fromJson(Map<String, dynamic>.from(item)));
        } else {
          throw const FormatException('Each expense entry must be an object.');
        }
      }
    }

    parsedExpenses.sort((a, b) => b.date.compareTo(a.date));

    return AppData(
      version: version,
      updatedAt: updatedAt,
      settings: settings,
      expenses: parsedExpenses,
    );
  }
}
