import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/expense_editor_sheet.dart';
import '../widgets/expense_tile.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  ExpenseCategory? _categoryFilter;
  PaymentMethod? _paymentFilter;
  DateTime? _monthFilter;
  String? _selectedId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _categoryFilter != null ||
      _paymentFilter != null ||
      _monthFilter != null;

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _categoryFilter = null;
      _paymentFilter = null;
      _monthFilter = null;
    });
  }

  void _shiftMonth(int delta, DateTime now) {
    final base = _monthFilter ?? DateTime(now.year, now.month);
    setState(() {
      _monthFilter = DateTime(base.year, base.month + delta);
    });
  }

  Future<void> _deleteWithUndo(Expense expense) async {
    final controller = ExpenseScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final removed = await controller.deleteExpense(expense.id);
    if (removed == null) return;
    if (mounted && _selectedId == removed.id) {
      setState(() => _selectedId = null);
    }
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
    final width = MediaQuery.sizeOf(context).width;
    final hPad = AppBreakpoints.horizontalPadding(width);
    final isSplit = AppBreakpoints.isSplitView(width);
    final showRail = AppBreakpoints.isTablet(width);

    final filtered = controller.filterExpenses(
      query: _query,
      category: _categoryFilter,
      paymentMethod: _paymentFilter,
      month: _monthFilter,
    );
    final filteredTotal =
        filtered.fold<double>(0.0, (sum, item) => sum + item.amount);
    final groups = controller.groupByDay(filtered);

    Expense? selectedExpense;
    if (isSplit && filtered.isNotEmpty) {
      selectedExpense = filtered
              .where((e) => e.id == _selectedId)
              .firstOrNull ??
          filtered.first;
    }

    final scheme = Theme.of(context).colorScheme;
    final textSecondary = AppColors.textSecondary(context);

    final header = Padding(
      padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Expenses',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${filtered.length} ${filtered.length == 1 ? 'entry' : 'entries'} · ${AppFormatters.currency(filteredTotal, currency)}',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border(context)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Previous month',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _shiftMonth(-1, now),
                      icon: const Icon(Icons.chevron_left_rounded, size: 20),
                    ),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _monthFilter = _monthFilter == null
                              ? DateTime(now.year, now.month)
                              : null;
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        child: Text(
                          _monthFilter == null
                              ? 'All months'
                              : AppFormatters.shortMonthYear(_monthFilter!),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _shiftMonth(1, now),
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search title, note, category, amount...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              PopupMenuButton<PaymentMethod?>(
                tooltip: 'Filter by payment method',
                initialValue: _paymentFilter,
                onSelected: (value) => setState(() => _paymentFilter = value),
                itemBuilder: (menuContext) => [
                  const PopupMenuItem<PaymentMethod?>(
                    value: null,
                    child: Text('All payments'),
                  ),
                  ...PaymentMethod.values.map(
                    (method) => PopupMenuItem<PaymentMethod?>(
                      value: method,
                      child: Row(
                        children: [
                          Icon(method.icon, size: 18),
                          const SizedBox(width: 10),
                          Text(method.label),
                        ],
                      ),
                    ),
                  ),
                ],
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: _paymentFilter != null
                        ? scheme.primary.withValues(alpha: 0.14)
                        : AppColors.subtle(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _paymentFilter != null
                          ? scheme.primary.withValues(alpha: 0.45)
                          : AppColors.border(context),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _paymentFilter?.icon ?? Icons.filter_list_rounded,
                        size: 19,
                        color: _paymentFilter != null
                            ? scheme.primary
                            : textSecondary,
                      ),
                      if (_paymentFilter != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          _paymentFilter!.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: const Text('All'),
                    selected: _categoryFilter == null,
                    onSelected: (_) => setState(() => _categoryFilter = null),
                  ),
                ),
                ...ExpenseCategory.values.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      showCheckmark: false,
                      avatar: Icon(
                        category.icon,
                        size: 15,
                        color: _categoryFilter == category
                            ? category.color
                            : textSecondary,
                      ),
                      label: Text(category.shortLabel),
                      selected: _categoryFilter == category,
                      selectedColor: category.color.withValues(alpha: 0.16),
                      side: BorderSide(
                        color: _categoryFilter == category
                            ? category.color.withValues(alpha: 0.5)
                            : AppColors.border(context),
                      ),
                      onSelected: (_) {
                        setState(() {
                          _categoryFilter =
                              _categoryFilter == category ? null : category;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_hasActiveFilters) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.filter_alt_off_rounded, size: 17),
                label: const Text('Reset filters'),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );

    final listContent = groups.isEmpty
        ? EmptyStateView(
            icon: Icons.search_off_rounded,
            title: controller.expenses.isEmpty
                ? 'No expenses recorded'
                : 'No matching expenses',
            subtitle: controller.expenses.isEmpty
                ? 'Tap Add Expense to log your first entry.'
                : 'Try adjusting your search or clearing active filters.',
            actionLabel: _hasActiveFilters ? 'Reset filters' : 'Add Expense',
            onAction: _hasActiveFilters
                ? _resetFilters
                : () => showExpenseEditor(context),
          )
        : ListView.builder(
            padding: EdgeInsets.fromLTRB(
              isSplit ? hPad : hPad,
              4,
              isSplit ? 16 : hPad,
              showRail ? 28 : 96,
            ),
            itemCount: groups.length,
            itemBuilder: (context, groupIndex) {
              final entry = groups[groupIndex];
              final day = entry.key;
              final items = entry.value;
              final dayTotal = items.fold<double>(
                0.0,
                (sum, item) => sum + item.amount,
              );

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppFormatters.dayHeading(day, now: now),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            AppFormatters.currency(dayTotal, currency),
                            style: AppTheme.amountStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: List.generate(items.length, (itemIndex) {
                          final expense = items[itemIndex];
                          final isSelected =
                              isSplit && selectedExpense?.id == expense.id;
                          return Column(
                            children: [
                              if (itemIndex > 0)
                                const Divider(
                                  height: 1,
                                  indent: 70,
                                  endIndent: 14,
                                ),
                              ExpenseTile(
                                expense: expense,
                                currency: currency,
                                selected: isSelected,
                                onTap: () {
                                  if (isSplit) {
                                    setState(() => _selectedId = expense.id);
                                  } else {
                                    showExpenseEditor(
                                      context,
                                      expense: expense,
                                    );
                                  }
                                },
                                onDelete: () => _deleteWithUndo(expense),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              );
            },
          );

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const Divider(height: 1),
          Expanded(
            child: isSplit
                ? Row(
                    children: [
                      Expanded(flex: 5, child: listContent),
                      const VerticalDivider(width: 1),
                      Expanded(
                        flex: 4,
                        child: selectedExpense == null
                            ? const EmptyStateView(
                                icon: Icons.receipt_long_outlined,
                                title: 'Select an expense',
                                subtitle:
                                    'Choose an entry from the list to inspect details.',
                              )
                            : _ExpenseDetailPane(
                                expense: selectedExpense,
                                currency: currency,
                                dayExpenses: controller
                                    .expensesForDay(selectedExpense.date),
                                onEdit: () => showExpenseEditor(
                                  context,
                                  expense: selectedExpense,
                                ),
                                onDuplicate: () async {
                                  await controller
                                      .duplicateExpense(selectedExpense!);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Expense duplicated'),
                                      ),
                                    );
                                  }
                                },
                                onDelete: () =>
                                    _deleteWithUndo(selectedExpense!),
                              ),
                      ),
                    ],
                  )
                : listContent,
          ),
        ],
      ),
    );
  }
}

class _ExpenseDetailPane extends StatelessWidget {
  const _ExpenseDetailPane({
    required this.expense,
    required this.currency,
    required this.dayExpenses,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
  });

  final Expense expense;
  final CurrencyOption currency;
  final List<Expense> dayExpenses;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary = AppColors.textSecondary(context);
    final danger = AppColors.danger(context);
    final dayTotal =
        dayExpenses.fold<double>(0.0, (sum, item) => sum + item.amount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: expense.category.color.withValues(
                            alpha: isDark ? 0.22 : 0.14,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          expense.category.icon,
                          size: 26,
                          color: expense.category.color,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              expense.title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              expense.category.label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: expense.category.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '-${AppFormatters.currency(expense.amount, currency)}',
                    style: AppTheme.amountStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  _DetailMetaRow(
                    icon: Icons.schedule_rounded,
                    label: 'Date & Time',
                    value: AppFormatters.shortDateTime(expense.date),
                  ),
                  const SizedBox(height: 14),
                  _DetailMetaRow(
                    icon: expense.paymentMethod.icon,
                    label: 'Payment Method',
                    value: expense.paymentMethod.label,
                  ),
                  const SizedBox(height: 14),
                  _DetailMetaRow(
                    icon: Icons.notes_rounded,
                    label: 'Note',
                    value: expense.note.trim().isEmpty
                        ? 'No note added'
                        : expense.note.trim(),
                    muted: expense.note.trim().isEmpty,
                  ),
                  const SizedBox(height: 14),
                  _DetailMetaRow(
                    icon: Icons.summarize_outlined,
                    label: 'Day Total',
                    value:
                        '${AppFormatters.currency(dayTotal, currency)} (${dayExpenses.length} ${dayExpenses.length == 1 ? 'item' : 'items'})',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDuplicate,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Duplicate'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: danger,
              side: BorderSide(color: danger.withValues(alpha: 0.45)),
            ),
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline_rounded, size: 18, color: danger),
            label: const Text('Delete Expense'),
          ),
          const SizedBox(height: 10),
          Text(
            'Tip: Swipe left on any row to quickly delete with Undo.',
            style: TextStyle(fontSize: 12, color: textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _DetailMetaRow extends StatelessWidget {
  const _DetailMetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.muted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final textSecondary = AppColors.textSecondary(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: textSecondary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: muted ? textSecondary : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
