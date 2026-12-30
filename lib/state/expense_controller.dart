import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../data/local_json_store.dart';
import '../data/seed_data.dart';
import '../models/expense.dart';
import '../utils/formatters.dart';

class DailyTotal {
  const DailyTotal({required this.date, required this.total});

  final DateTime date;
  final double total;
}

class MonthlyTotal {
  const MonthlyTotal({required this.month, required this.total});

  final DateTime month;
  final double total;
}

class CategoryTotal {
  const CategoryTotal({
    required this.category,
    required this.total,
    required this.count,
    required this.share,
  });

  final ExpenseCategory category;
  final double total;
  final int count;
  final double share;
}

class ExpenseController extends ChangeNotifier {
  ExpenseController({
    required JsonStorageAdapter storage,
    DateTime Function()? clock,
  })  : _storage = storage,
        _clock = clock ?? DateTime.now;

  final JsonStorageAdapter _storage;
  final DateTime Function() _clock;
  final Random _random = Random.secure();

  AppSettings _settings = const AppSettings();
  List<Expense> _expenses = [];
  StorageInfo? _storageInfo;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _lastError;
  bool _disposed = false;
  int _pendingWrites = 0;
  Future<void> _saveQueue = Future<void>.value();

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get lastError => _lastError;
  StorageInfo? get storageInfo => _storageInfo;
  AppSettings get settings => _settings;
  CurrencyOption get currency => _settings.currency;
  List<Expense> get expenses => List.unmodifiable(_expenses);
  DateTime get now => _clock();

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  String createId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hex(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();

    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  AppData _buildSnapshot() {
    return AppData(
      version: AppData.currentSchemaVersion,
      updatedAt: _clock(),
      settings: _settings,
      expenses: List<Expense>.from(_expenses),
    );
  }

  Future<void> _enqueueSave() {
    final snapshot = _buildSnapshot();
    _pendingWrites++;
    _isSaving = true;
    _safeNotify();

    _saveQueue = _saveQueue.then((_) async {
      try {
        final info = await _storage.save(snapshot);
        _storageInfo = info;
      } catch (error) {
        _lastError = 'Failed to save local JSON data: $error';
      } finally {
        _pendingWrites--;
        _isSaving = _pendingWrites > 0;
        _safeNotify();
      }
    });

    return _saveQueue;
  }

  Future<void> initialize() async {
    _isLoading = true;
    _lastError = null;
    _safeNotify();

    try {
      final result = await _storage.load();
      _storageInfo = result.info;

      if (result.data != null) {
        _settings = result.data!.settings;
        _expenses = List<Expense>.from(result.data!.expenses)
          ..sort((a, b) => b.date.compareTo(a.date));
      } else if (result.isFirstRun) {
        _settings = const AppSettings(sampleDataBannerVisible: true);
        _expenses = buildSampleExpenses(now: _clock());
        _isLoading = false;
        _safeNotify();
        await _enqueueSave();
        return;
      } else {
        _settings = const AppSettings();
        _expenses = [];
        _lastError = result.recoveryNotice;
        _isLoading = false;
        _safeNotify();
        await _enqueueSave();
        return;
      }
    } catch (error) {
      _settings = const AppSettings();
      _expenses = [];
      _lastError = 'Failed to load local JSON data: $error';
    }

    _isLoading = false;
    _safeNotify();
  }

  Future<void> addExpense({
    required String title,
    required double amount,
    required ExpenseCategory category,
    required DateTime date,
    required PaymentMethod paymentMethod,
    String note = '',
  }) {
    final expense = Expense(
      id: createId(),
      title: title.trim(),
      amount: amount,
      category: category,
      date: date,
      paymentMethod: paymentMethod,
      note: note.trim(),
    );
    _expenses = [expense, ..._expenses]
      ..sort((a, b) => b.date.compareTo(a.date));
    return _enqueueSave();
  }

  Future<void> updateExpense(Expense updated) {
    final index = _expenses.indexWhere((e) => e.id == updated.id);
    if (index == -1) {
      return Future<void>.value();
    }
    final next = List<Expense>.from(_expenses);
    next[index] = updated.copyWith(
      title: updated.title.trim(),
      note: updated.note.trim(),
    );
    next.sort((a, b) => b.date.compareTo(a.date));
    _expenses = next;
    return _enqueueSave();
  }

  Future<Expense?> deleteExpense(String id) async {
    final index = _expenses.indexWhere((e) => e.id == id);
    if (index == -1) {
      return null;
    }
    final removed = _expenses[index];
    final next = List<Expense>.from(_expenses)..removeAt(index);
    _expenses = next;
    await _enqueueSave();
    return removed;
  }

  Future<void> restoreExpense(Expense expense) {
    if (_expenses.any((e) => e.id == expense.id)) {
      return Future<void>.value();
    }
    _expenses = [..._expenses, expense]
      ..sort((a, b) => b.date.compareTo(a.date));
    return _enqueueSave();
  }

  Future<void> duplicateExpense(Expense source) {
    return addExpense(
      title: source.title,
      amount: source.amount,
      category: source.category,
      date: _clock(),
      paymentMethod: source.paymentMethod,
      note: source.note,
    );
  }

  Future<void> updateSettings(AppSettings updated) {
    _settings = updated;
    return _enqueueSave();
  }

  Future<void> dismissSampleBanner() {
    if (!_settings.sampleDataBannerVisible) {
      return Future<void>.value();
    }
    _settings = _settings.copyWith(sampleDataBannerVisible: false);
    return _enqueueSave();
  }

  Future<void> clearAllExpenses() {
    _expenses = [];
    _settings = _settings.copyWith(sampleDataBannerVisible: false);
    return _enqueueSave();
  }

  Future<void> loadSampleData() {
    _expenses = buildSampleExpenses(now: _clock());
    _settings = _settings.copyWith(sampleDataBannerVisible: true);
    return _enqueueSave();
  }

  Future<void> resetAllDefaults() {
    _settings = const AppSettings();
    _expenses = [];
    return _enqueueSave();
  }

  String exportJsonString() {
    return prettyJsonEncoder.convert(_buildSnapshot().toJson());
  }

  Future<String> readRawJsonFile() async {
    return _storage.readRaw();
  }

  Future<int> importJsonString(String rawJson) async {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('JSON content is empty.');
    }
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map) {
      throw const FormatException('Root JSON value must be an object.');
    }
    final data = AppData.fromJson(Map<String, dynamic>.from(decoded));
    _settings = data.settings.copyWith(sampleDataBannerVisible: false);
    _expenses = List<Expense>.from(data.expenses)
      ..sort((a, b) => b.date.compareTo(a.date));
    await _enqueueSave();
    return _expenses.length;
  }

  void clearError() {
    if (_lastError != null) {
      _lastError = null;
      _safeNotify();
    }
  }

  // Analytics & Filtering

  List<Expense> expensesForDay(DateTime day) {
    return _expenses.where((e) => AppFormatters.isSameDay(e.date, day)).toList();
  }

  double totalForDay(DateTime day) {
    var sum = 0.0;
    for (final e in _expenses) {
      if (AppFormatters.isSameDay(e.date, day)) {
        sum += e.amount;
      }
    }
    return sum;
  }

  List<Expense> expensesForMonth(DateTime month) {
    return _expenses
        .where((e) => AppFormatters.isSameMonth(e.date, month))
        .toList();
  }

  double totalForMonth(DateTime month) {
    var sum = 0.0;
    for (final e in _expenses) {
      if (AppFormatters.isSameMonth(e.date, month)) {
        sum += e.amount;
      }
    }
    return sum;
  }

  List<Expense> expensesForYear(int year) {
    return _expenses.where((e) => e.date.year == year).toList();
  }

  double totalForYear(int year) {
    var sum = 0.0;
    for (final e in _expenses) {
      if (e.date.year == year) {
        sum += e.amount;
      }
    }
    return sum;
  }

  List<DailyTotal> lastNDaysTotals(int days, {DateTime? endDate}) {
    final end = AppFormatters.dateOnly(endDate ?? _clock());
    final results = <DailyTotal>[];
    for (var i = days - 1; i >= 0; i--) {
      final day = DateTime(end.year, end.month, end.day - i);
      results.add(DailyTotal(date: day, total: totalForDay(day)));
    }
    return results;
  }

  List<DailyTotal> dailyTotalsForMonth(DateTime month) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final totals = List<double>.filled(daysInMonth, 0.0);
    for (final e in _expenses) {
      if (e.date.year == month.year && e.date.month == month.month) {
        totals[e.date.day - 1] += e.amount;
      }
    }
    return List<DailyTotal>.generate(
      daysInMonth,
      (index) => DailyTotal(
        date: DateTime(month.year, month.month, index + 1),
        total: totals[index],
      ),
    );
  }

  List<MonthlyTotal> monthlyTotalsForYear(int year) {
    final totals = List<double>.filled(12, 0.0);
    for (final e in _expenses) {
      if (e.date.year == year) {
        totals[e.date.month - 1] += e.amount;
      }
    }
    return List<MonthlyTotal>.generate(
      12,
      (index) => MonthlyTotal(
        month: DateTime(year, index + 1),
        total: totals[index],
      ),
    );
  }

  List<CategoryTotal> categoryBreakdown(List<Expense> subset) {
    final totals = <ExpenseCategory, double>{};
    final counts = <ExpenseCategory, int>{};
    var grandTotal = 0.0;

    for (final e in subset) {
      totals[e.category] = (totals[e.category] ?? 0.0) + e.amount;
      counts[e.category] = (counts[e.category] ?? 0) + 1;
      grandTotal += e.amount;
    }

    final list = totals.entries.map((entry) {
      final share = grandTotal > 0 ? entry.value / grandTotal : 0.0;
      return CategoryTotal(
        category: entry.key,
        total: entry.value,
        count: counts[entry.key] ?? 0,
        share: share,
      );
    }).toList();

    list.sort((a, b) => b.total.compareTo(a.total));
    return list;
  }

  List<Expense> filterExpenses({
    String query = '',
    ExpenseCategory? category,
    PaymentMethod? paymentMethod,
    DateTime? month,
  }) {
    final q = query.trim().toLowerCase();
    return _expenses.where((e) {
      if (category != null && e.category != category) {
        return false;
      }
      if (paymentMethod != null && e.paymentMethod != paymentMethod) {
        return false;
      }
      if (month != null && !AppFormatters.isSameMonth(e.date, month)) {
        return false;
      }
      if (q.isNotEmpty) {
        final matches = e.title.toLowerCase().contains(q) ||
            e.note.toLowerCase().contains(q) ||
            e.category.label.toLowerCase().contains(q) ||
            e.paymentMethod.label.toLowerCase().contains(q) ||
            e.amount.toStringAsFixed(2).contains(q);
        if (!matches) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<MapEntry<DateTime, List<Expense>>> groupByDay(List<Expense> items) {
    final groups = <DateTime, List<Expense>>{};
    for (final e in items) {
      final key = AppFormatters.dateOnly(e.date);
      groups.putIfAbsent(key, () => []).add(e);
    }
    final entries = groups.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    for (final entry in entries) {
      entry.value.sort((a, b) => b.date.compareTo(a.date));
    }
    return entries;
  }
}

class ExpenseScope extends InheritedNotifier<ExpenseController> {
  const ExpenseScope({
    super.key,
    required ExpenseController controller,
    required super.child,
  }) : super(notifier: controller);

  static ExpenseController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ExpenseScope>();
    assert(scope != null, 'ExpenseScope not found in widget tree.');
    return scope!.notifier!;
  }

  static ExpenseController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ExpenseScope>();
    assert(scope != null, 'ExpenseScope not found in widget tree.');
    return scope!.notifier!;
  }
}
