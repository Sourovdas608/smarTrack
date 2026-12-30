import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/expense_editor_sheet.dart';
import '../widgets/expense_tile.dart';
import '../widgets/summary_hero_card.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenExpenses,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenExpenses;
  final VoidCallback onOpenSettings;

  static const List<ExpenseCategory> _quickAddCategories = [
    ExpenseCategory.food,
    ExpenseCategory.groceries,
    ExpenseCategory.transport,
    ExpenseCategory.shopping,
    ExpenseCategory.bills,
    ExpenseCategory.health,
  ];

  String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _confirmClearSample(BuildContext context) async {
    final controller = ExpenseScope.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear sample expenses?'),
        content: const Text(
          'This removes all current expenses from local JSON so you can start fresh.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.clearAllExpenses();
    }
  }

  Future<void> _deleteWithUndo(BuildContext context, Expense expense) async {
    final controller = ExpenseScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final removed = await controller.deleteExpense(expense.id);
    if (removed == null) return;
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted "${removed.title}"'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => controller.restoreExpense(removed),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = ExpenseScope.of(context);
    final now = controller.now;
    final currency = controller.currency;
    final settings = controller.settings;
    final width = MediaQuery.sizeOf(context).width;
    final hPad = AppBreakpoints.horizontalPadding(width);
    final showRail = AppBreakpoints.isTablet(width);
    final isWide = AppBreakpoints.isWide(width);

    final monthExpenses = controller.expensesForMonth(now);
    final monthTotal = controller.totalForMonth(now);
    final todayExpenses = controller.expensesForDay(now);
    final todayTotal = controller.totalForDay(now);
    final last7 = controller.lastNDaysTotals(7, endDate: now);
    final topCategories =
        controller.categoryBreakdown(monthExpenses).take(4).toList();
    final recentExpenses = controller.expenses.take(7).toList();

    final barItems = last7.map((entry) {
      final isToday = AppFormatters.isSameDay(entry.date, now);
      return BarChartItem(
        label: AppFormatters.weekdayShort(entry.date),
        tooltipTitle: isToday
            ? 'Today (${AppFormatters.shortDate(entry.date)})'
            : AppFormatters.dayHeading(entry.date, now: now),
        value: entry.total,
        isHighlighted: isToday,
      );
    }).toList();

    final scheme = Theme.of(context).colorScheme;
    final textSecondary = AppColors.textSecondary(context);

    final heroCard = SummaryHeroCard(
      month: now,
      monthTotal: monthTotal,
      todayTotal: todayTotal,
      todayCount: todayExpenses.length,
      monthlyBudget: settings.monthlyBudget,
      dailyBudget: settings.dailyBudget,
      currency: currency,
      onTapBudget: () => showBudgetDialog(context),
    );

    final quickAddSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Add',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _quickAddCategories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = _quickAddCategories[index];
              return ActionChip(
                avatar: Icon(
                  category.icon,
                  size: 16,
                  color: category.color,
                ),
                label: Text(category.shortLabel),
                onPressed: () => showExpenseEditor(
                  context,
                  initialCategory: category,
                ),
              );
            },
          ),
        ),
      ],
    );

    final weeklyChartCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Last 7 Days',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (settings.dailyBudget > 0)
                  Text(
                    'Target ${AppFormatters.compactCurrency(settings.dailyBudget, currency)}/d',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            SpendingBarChart(
              data: barItems,
              currency: currency,
              budgetLine:
                  settings.dailyBudget > 0 ? settings.dailyBudget : null,
              height: 168,
            ),
          ],
        ),
      ),
    );

    final topCategoriesCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top Categories',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              AppFormatters.monthYear(now),
              style: TextStyle(fontSize: 12.5, color: textSecondary),
            ),
            const SizedBox(height: 14),
            if (topCategories.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No spending recorded this month yet.',
                  style: TextStyle(fontSize: 13, color: textSecondary),
                ),
              )
            else
              Column(
                children: List.generate(topCategories.length, (index) {
                  final item = topCategories[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == topCategories.length - 1 ? 0 : 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              item.category.icon,
                              size: 16,
                              color: item.category.color,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.category.label,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AppFormatters.currency(item.total, currency),
                              style: AppTheme.amountStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: item.share.clamp(0.0, 1.0),
                            minHeight: 7,
                            backgroundColor: AppColors.subtle(context),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              item.category.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
          ],
        ),
      ),
    );

    final recentCard = Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Recent Expenses',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: onOpenExpenses,
                  child: const Text('See all'),
                ),
              ],
            ),
          ),
          if (recentExpenses.isEmpty)
            EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title: 'No expenses yet',
              subtitle: 'Tap Add Expense or a quick category to get started.',
              actionLabel: 'Add Expense',
              onAction: () => showExpenseEditor(context),
            )
          else
            Column(
              children: List.generate(recentExpenses.length, (index) {
                final expense = recentExpenses[index];
                final isToday = AppFormatters.isSameDay(expense.date, now);
                return Column(
                  children: [
                    if (index > 0)
                      const Divider(height: 1, indent: 70, endIndent: 14),
                    ExpenseTile(
                      expense: expense,
                      currency: currency,
                      showDate: !isToday,
                      onTap: () => showExpenseEditor(context, expense: expense),
                      onDelete: () => _deleteWithUndo(context, expense),
                    ),
                  ],
                );
              }),
            ),
        ],
      ),
    );

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, showRail ? 32 : 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (!showRail) ...[
                            Text(
                              'smarTrack · ',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: scheme.primary,
                              ),
                            ),
                          ],
                          Flexible(
                            child: Text(
                              AppFormatters.headerDate(now),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _greeting(now),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.subtle(context),
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: onOpenSettings,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.border(context)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            controller.isSaving
                                ? Icons.sync_rounded
                                : Icons.data_object_rounded,
                            size: 15,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            controller.isSaving ? 'Saving' : 'JSON',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (controller.lastError != null) ...[
              const SizedBox(height: 14),
              _NoticeBanner(
                icon: Icons.warning_amber_rounded,
                message: controller.lastError!,
                accentColor: AppColors.danger(context),
                onDismiss: controller.clearError,
              ),
            ],
            if (settings.sampleDataBannerVisible) ...[
              const SizedBox(height: 14),
              _NoticeBanner(
                icon: Icons.info_outline_rounded,
                message: 'Showing sample expenses saved in local JSON.',
                accentColor: scheme.primary,
                actionLabel: 'Clear sample',
                onAction: () => _confirmClearSample(context),
                onDismiss: controller.dismissSampleBanner,
              ),
            ],
            const SizedBox(height: 18),
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heroCard,
                        const SizedBox(height: 18),
                        quickAddSection,
                        const SizedBox(height: 18),
                        weeklyChartCard,
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        topCategoriesCard,
                        const SizedBox(height: 18),
                        recentCard,
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              heroCard,
              const SizedBox(height: 18),
              quickAddSection,
              const SizedBox(height: 18),
              weeklyChartCard,
              const SizedBox(height: 18),
              topCategoriesCard,
              const SizedBox(height: 18),
              recentCard,
            ],
          ],
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.message,
    required this.accentColor,
    this.actionLabel,
    this.onAction,
    required this.onDismiss,
  });

  final IconData icon;
  final String message;
  final Color accentColor;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accentColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
