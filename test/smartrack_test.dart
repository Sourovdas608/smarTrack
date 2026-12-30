import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartrack/data/local_json_store.dart';
import 'package:smartrack/main.dart';
import 'package:smartrack/models/expense.dart';
import 'package:smartrack/state/expense_controller.dart';

void main() {
  test('persists expenses and settings to real disk JSON across restarts',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('smartrack_test_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final storage = FileJsonStorageAdapter(
      directoryProvider: () async => tempDir,
    );
    final fixedNow = DateTime(2026, 12, 30, 12, 0);

    final first = ExpenseController(storage: storage, clock: () => fixedNow);
    await first.initialize();

    final dataFile =
        File('${tempDir.path}${Platform.pathSeparator}smartrack_data.json');
    expect(await dataFile.exists(), isTrue);
    expect(first.expenses.length, 18);
    expect(first.settings.sampleDataBannerVisible, isTrue);

    await first.updateSettings(
      first.settings.copyWith(
        currencyCode: 'BDT',
        monthlyBudget: 25000,
        dailyBudget: 900,
        themeMode: AppThemePreference.dark,
      ),
    );
    await first.addExpense(
      title: 'Rickshaw Ride',
      amount: 120,
      category: ExpenseCategory.transport,
      date: fixedNow,
      paymentMethod: PaymentMethod.cash,
      note: 'To office',
    );

    final rawJson =
        jsonDecode(await dataFile.readAsString()) as Map<String, dynamic>;
    expect(rawJson['version'], 1);

    final restarted = ExpenseController(storage: storage, clock: () => fixedNow);
    await restarted.initialize();

    expect(restarted.settings.currencyCode, 'BDT');
    expect(restarted.settings.monthlyBudget, 25000);
    expect(restarted.settings.dailyBudget, 900);
    expect(restarted.settings.themeMode, AppThemePreference.dark);
    expect(restarted.expenses.length, 19);
    expect(
      restarted.expenses.any((e) => e.title == 'Rickshaw Ride' && e.amount == 120),
      isTrue,
    );
  });

  test('recovers safely from corrupt JSON and saves backup file', () async {
    final tempDir = await Directory.systemTemp.createTemp('smartrack_corrupt_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    const corruptContent = '{not valid json!!!';
    final dataFile =
        File('${tempDir.path}${Platform.pathSeparator}smartrack_data.json');
    await dataFile.writeAsString(corruptContent);

    final storage = FileJsonStorageAdapter(
      directoryProvider: () async => tempDir,
    );
    final controller = ExpenseController(storage: storage);
    await controller.initialize();

    expect(controller.expenses, isEmpty);
    expect(controller.lastError, isNotNull);

    final backupFile = File(
      '${tempDir.path}${Platform.pathSeparator}smartrack_data.json.corrupt.bak',
    );
    expect(await backupFile.exists(), isTrue);
    expect(await backupFile.readAsString(), corruptContent);
  });

  test('supports JSON export/import round-trip, delete, and undo restore',
      () async {
    final fixedNow = DateTime(2026, 12, 30, 10, 30);
    final storage = MemoryJsonStorageAdapter();
    final controller = ExpenseController(storage: storage, clock: () => fixedNow);
    await controller.initialize();

    final exported = controller.exportJsonString();
    final firstExpense = controller.expenses.first;
    final dayTotalBefore = controller.totalForDay(firstExpense.date);

    final removed = await controller.deleteExpense(firstExpense.id);
    expect(removed, isNotNull);
    expect(
      controller.totalForDay(firstExpense.date),
      closeTo(dayTotalBefore - firstExpense.amount, 0.001),
    );

    await controller.restoreExpense(removed!);
    expect(
      controller.totalForDay(firstExpense.date),
      closeTo(dayTotalBefore, 0.001),
    );

    await controller.clearAllExpenses();
    expect(controller.expenses, isEmpty);

    final importedCount = await controller.importJsonString(exported);
    expect(importedCount, 18);
    expect(controller.settings.sampleDataBannerVisible, isFalse);

    expect(
      () => controller.importJsonString('not-json'),
      throwsA(isA<FormatException>()),
    );
  });

  testWidgets('phone layout uses NavigationBar and saves a new expense',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = MemoryJsonStorageAdapter();
    final controller = ExpenseController(
      storage: storage,
      clock: () => DateTime(2026, 12, 30, 14, 0),
    );
    await controller.initialize();

    await tester.pumpWidget(SmarTrackApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.text('Add Expense').first);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '19.50');
    await tester.enterText(fields.at(1), 'Burger Lunch');
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    expect(
      controller.expenses.any((e) => e.title == 'Burger Lunch' && e.amount == 19.5),
      isTrue,
    );
  });

  testWidgets('iPad landscape layout uses extended NavigationRail and split view',
      (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = MemoryJsonStorageAdapter();
    final controller = ExpenseController(
      storage: storage,
      clock: () => DateTime(2026, 12, 30, 14, 0),
    );
    await controller.initialize();

    await tester.pumpWidget(SmarTrackApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Local JSON'), findsOneWidget);

    await tester.tap(find.text('Expenses').first);
    await tester.pumpAndSettle();
    expect(find.text('Duplicate'), findsOneWidget);
    expect(find.text('Delete Expense'), findsOneWidget);

    await tester.tap(find.text('Insights').first);
    await tester.pumpAndSettle();
    expect(find.text('Category Breakdown'), findsOneWidget);

    await tester.tap(find.text('Settings').first);
    await tester.pumpAndSettle();
    expect(find.text('Local JSON Storage'), findsOneWidget);
    expect(find.text('View JSON'), findsOneWidget);
  });
}
