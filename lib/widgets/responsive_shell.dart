import 'package:flutter/material.dart';

import '../screens/expenses_screen.dart';
import '../screens/home_screen.dart';
import '../screens/insights_screen.dart';
import '../screens/settings_screen.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import 'expense_editor_sheet.dart';

class ResponsiveShell extends StatefulWidget {
  const ResponsiveShell({super.key});

  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final controller = ExpenseScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isTablet = AppBreakpoints.isTablet(width);
    final isExpanded = AppBreakpoints.isExpanded(width);
    final scheme = Theme.of(context).colorScheme;
    final textSecondary = AppColors.textSecondary(context);

    final pages = [
      HomeScreen(
        onOpenExpenses: () => setState(() => _index = 1),
        onOpenSettings: () => setState(() => _index = 3),
      ),
      const ExpensesScreen(),
      const InsightsScreen(),
      const SettingsScreen(),
    ];

    final content = IndexedStack(
      index: _index,
      children: pages,
    );

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.card(context),
                border: Border(
                  right: BorderSide(color: AppColors.border(context)),
                ),
              ),
              child: NavigationRail(
                extended: isExpanded,
                minWidth: 78,
                minExtendedWidth: 224,
                selectedIndex: _index,
                onDestinationSelected: (next) => setState(() => _index = next),
                leading: SizedBox(
                  width: isExpanded ? 224 : 78,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isExpanded ? 16 : 0,
                      16,
                      isExpanded ? 16 : 0,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: isExpanded
                          ? CrossAxisAlignment.stretch
                          : CrossAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisSize:
                              isExpanded ? MainAxisSize.max : MainAxisSize.min,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.account_balance_wallet_rounded,
                                size: 21,
                                color: scheme.onPrimary,
                              ),
                            ),
                            if (isExpanded) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'smarTrack',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      'Daily Expenses',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 18),
                        if (isExpanded)
                          FilledButton.icon(
                            onPressed: () => showExpenseEditor(context),
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: const Text('Add Expense'),
                          )
                        else
                          FloatingActionButton.small(
                            elevation: 0,
                            tooltip: 'Add Expense',
                            onPressed: () => showExpenseEditor(context),
                            child: const Icon(Icons.add_rounded),
                          ),
                      ],
                    ),
                  ),
                ),
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: isExpanded ? 224 : 78,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          isExpanded ? 16 : 8,
                          12,
                          isExpanded ? 16 : 8,
                          18,
                        ),
                        child: isExpanded
                            ? _ExpandedJsonStatusPill(
                                recordCount: controller.expenses.length,
                                isSaving: controller.isSaving,
                                onTap: () => setState(() => _index = 3),
                              )
                            : Tooltip(
                                message: controller.isSaving
                                    ? 'Saving JSON…'
                                    : 'Local JSON (${controller.expenses.length})',
                                child: IconButton(
                                  onPressed: () => setState(() => _index = 3),
                                  icon: Icon(
                                    controller.isSaving
                                        ? Icons.sync_rounded
                                        : Icons.data_object_rounded,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: Text('Overview'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long_rounded),
                    label: Text('Expenses'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.pie_chart_outline_rounded),
                    selectedIcon: Icon(Icons.pie_chart_rounded),
                    label: Text('Insights'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings_rounded),
                    label: Text('Settings'),
                  ),
                ],
              ),
            ),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      body: content,
      floatingActionButton: _index == 3
          ? null
          : FloatingActionButton.extended(
              elevation: 2,
              onPressed: () => showExpenseEditor(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add Expense',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.border(context)),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (next) => setState(() => _index = next),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Expenses',
            ),
            NavigationDestination(
              icon: Icon(Icons.pie_chart_outline_rounded),
              selectedIcon: Icon(Icons.pie_chart_rounded),
              label: 'Insights',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandedJsonStatusPill extends StatelessWidget {
  const _ExpandedJsonStatusPill({
    required this.recordCount,
    required this.isSaving,
    required this.onTap,
  });

  final int recordCount;
  final bool isSaving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textSecondary = AppColors.textSecondary(context);

    return Material(
      color: AppColors.subtle(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border(context)),
          ),
          child: Row(
            children: [
              Icon(
                isSaving ? Icons.sync_rounded : Icons.data_object_rounded,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isSaving ? 'Saving JSON…' : 'Local JSON',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$recordCount ${recordCount == 1 ? 'record' : 'records'} offline',
                      style: TextStyle(
                        fontSize: 11,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
