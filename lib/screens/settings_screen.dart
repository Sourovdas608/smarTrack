import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showBudgetDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => const _BudgetDialog(),
  );
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog();

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _monthlyController;
  late final TextEditingController _dailyController;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final settings = ExpenseScope.read(context).settings;
    _monthlyController = TextEditingController(
      text: settings.monthlyBudget % 1 == 0
          ? settings.monthlyBudget.toStringAsFixed(0)
          : settings.monthlyBudget.toStringAsFixed(2),
    );
    _dailyController = TextEditingController(
      text: settings.dailyBudget % 1 == 0
          ? settings.dailyBudget.toStringAsFixed(0)
          : settings.dailyBudget.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _monthlyController.dispose();
    _dailyController.dispose();
    super.dispose();
  }

  String? _validateBudget(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Enter 0 to disable';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      return 'Enter a valid number >= 0';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = ExpenseScope.read(context);
    final monthly = double.parse(_monthlyController.text.trim());
    final daily = double.parse(_dailyController.text.trim());
    await controller.updateSettings(
      controller.settings.copyWith(
        monthlyBudget: monthly,
        dailyBudget: daily,
      ),
    );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = ExpenseScope.of(context).currency;
    final textSecondary = AppColors.textSecondary(context);

    return AlertDialog(
      title: const Text('Budgets'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Set 0 to disable a budget target.',
                style: TextStyle(fontSize: 13, color: textSecondary),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _monthlyController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'^\d*\.?\d{0,2}'),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'Monthly Budget',
                  prefixText: '${currency.symbol} ',
                ),
                validator: _validateBudget,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _dailyController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'^\d*\.?\d{0,2}'),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'Daily Target',
                  prefixText: '${currency.symbol} ',
                ),
                validator: _validateBudget,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickCurrency(BuildContext context) async {
    final controller = ExpenseScope.read(context);
    final current = controller.currency;
    final selected = await showDialog<CurrencyOption>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return SimpleDialog(
          title: const Text('Select Currency'),
          children: CurrencyOption.all.map((option) {
            final isSelected = option.code == current.code;
            return SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(option),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(
                      option.symbol.trim(),
                      style: AppTheme.amountStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? scheme.primary : null,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${option.name} (${option.code})',
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: scheme.primary,
                    ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );

    if (selected != null && selected.code != current.code) {
      await controller.updateSettings(
        controller.settings.copyWith(currencyCode: selected.code),
      );
    }
  }

  Future<void> _viewJson(BuildContext context) async {
    final controller = ExpenseScope.read(context);
    final raw = await controller.readRawJsonFile();
    final content = raw.trim().isEmpty ? controller.exportJsonString() : raw;

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('smartrack_data.json'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 560,
              maxHeight: 420,
            ),
            child: Container(
              width: double.maxFinite,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.subtle(dialogContext),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border(dialogContext)),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  content,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ),
          actions: [
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: content));
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('JSON copied to clipboard')),
                  );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text('Copy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _copyBackup(BuildContext context) async {
    final controller = ExpenseScope.read(context);
    final jsonText = controller.exportJsonString();
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('JSON backup copied to clipboard')),
    );
  }

  Future<void> _importJson(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => const _ImportJsonDialog(),
    );
  }

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
    required Future<void> Function() onConfirm,
    String? successMessage,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final danger = AppColors.danger(dialogContext);
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: danger,
                      foregroundColor: Colors.white,
                    )
                  : null,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await onConfirm();
      if (context.mounted && successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ExpenseScope.of(context);
    final settings = controller.settings;
    final currency = controller.currency;
    final storageInfo = controller.storageInfo;
    final width = MediaQuery.sizeOf(context).width;
    final hPad = AppBreakpoints.horizontalPadding(width);
    final isWide = AppBreakpoints.isWide(width);

    final budgetsCard = _SettingsSectionCard(
      title: 'Budgets & Currency',
      icon: Icons.account_balance_wallet_outlined,
      children: [
        _SettingsRowTile(
          icon: Icons.calendar_month_rounded,
          title: 'Monthly Budget',
          subtitle: settings.monthlyBudget > 0
              ? AppFormatters.currency(settings.monthlyBudget, currency)
              : 'Disabled',
          onTap: () => showBudgetDialog(context),
        ),
        const Divider(height: 1),
        _SettingsRowTile(
          icon: Icons.today_rounded,
          title: 'Daily Target',
          subtitle: settings.dailyBudget > 0
              ? AppFormatters.currency(settings.dailyBudget, currency)
              : 'Disabled',
          onTap: () => showBudgetDialog(context),
        ),
        const Divider(height: 1),
        _SettingsRowTile(
          icon: Icons.currency_exchange_rounded,
          title: 'Currency',
          subtitle: '${currency.name} (${currency.code} · ${currency.symbol.trim()})',
          onTap: () => _pickCurrency(context),
        ),
      ],
    );

    final appearanceCard = _SettingsSectionCard(
      title: 'Appearance',
      icon: Icons.palette_outlined,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<AppThemePreference>(
              segments: AppThemePreference.values
                  .map(
                    (pref) => ButtonSegment<AppThemePreference>(
                      value: pref,
                      label: Text(pref.label),
                      icon: Icon(
                        switch (pref) {
                          AppThemePreference.system =>
                            Icons.brightness_auto_rounded,
                          AppThemePreference.light => Icons.light_mode_rounded,
                          AppThemePreference.dark => Icons.dark_mode_rounded,
                        },
                        size: 17,
                      ),
                    ),
                  )
                  .toList(),
              selected: {settings.themeMode},
              onSelectionChanged: (selection) {
                final next = selection.first;
                controller.updateSettings(settings.copyWith(themeMode: next));
              },
            ),
          ),
        ),
      ],
    );

    final storageCard = _SettingsSectionCard(
      title: 'Local JSON Storage',
      icon: Icons.data_object_rounded,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StorageStatChip(
                    label: 'Records',
                    value: '${controller.expenses.length}',
                  ),
                  _StorageStatChip(
                    label: 'File Size',
                    value: AppFormatters.fileSize(storageInfo?.sizeBytes ?? 0),
                  ),
                  const _StorageStatChip(
                    label: 'Mode',
                    value: 'Offline',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.subtle(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      storageInfo?.filePath ?? 'smartrack_data.json',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      storageInfo?.lastSaved != null
                          ? 'Last saved ${AppFormatters.shortDateTime(storageInfo!.lastSaved!)}'
                          : 'Waiting for first save',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => _viewJson(context),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('View JSON'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _copyBackup(context),
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy Backup'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _importJson(context),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Import JSON'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final danger = AppColors.danger(context);
    final dataManagementCard = _SettingsSectionCard(
      title: 'Data Management',
      icon: Icons.storage_rounded,
      children: [
        _SettingsRowTile(
          icon: Icons.auto_awesome_outlined,
          title: 'Load Sample Data',
          subtitle: 'Replace current records with 18 sample expenses',
          onTap: () => _confirmAction(
            context,
            title: 'Load sample data?',
            message:
                'This replaces your current expense list with 18 sample entries saved in smartrack_data.json.',
            confirmLabel: 'Load Sample',
            onConfirm: controller.loadSampleData,
            successMessage: 'Loaded 18 sample expenses',
          ),
        ),
        const Divider(height: 1),
        _SettingsRowTile(
          icon: Icons.delete_sweep_outlined,
          iconColor: danger,
          title: 'Clear All Expenses',
          titleColor: danger,
          subtitle: 'Remove all recorded expenses from local JSON',
          onTap: () => _confirmAction(
            context,
            title: 'Clear all expenses?',
            message:
                'This permanently deletes all ${controller.expenses.length} expenses from smartrack_data.json.',
            confirmLabel: 'Clear All',
            destructive: true,
            onConfirm: controller.clearAllExpenses,
            successMessage: 'All expenses cleared',
          ),
        ),
        const Divider(height: 1),
        _SettingsRowTile(
          icon: Icons.restart_alt_rounded,
          iconColor: danger,
          title: 'Reset App Defaults',
          titleColor: danger,
          subtitle: 'Reset budgets, currency, theme, and clear all expenses',
          onTap: () => _confirmAction(
            context,
            title: 'Reset app defaults?',
            message:
                'Budgets, currency, and theme will return to defaults and all expenses will be cleared.',
            confirmLabel: 'Reset',
            destructive: true,
            onConfirm: controller.resetAllDefaults,
            successMessage: 'App defaults restored',
          ),
        ),
      ],
    );

    final aboutCard = Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.account_balance_wallet_rounded,
                size: 20,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'smarTrack · v1.0.0',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Daily expense tracker with 100% offline local JSON storage.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Settings',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Preferences, budgets, and offline JSON storage',
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 18),
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        budgetsCard,
                        const SizedBox(height: 16),
                        appearanceCard,
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        storageCard,
                        const SizedBox(height: 16),
                        dataManagementCard,
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              budgetsCard,
              const SizedBox(height: 16),
              appearanceCard,
              const SizedBox(height: 16),
              storageCard,
              const SizedBox(height: 16),
              dataManagementCard,
            ],
            const SizedBox(height: 16),
            aboutCard,
          ],
        ),
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Icon(icon, size: 19, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }
}

class _SettingsRowTile extends StatelessWidget {
  const _SettingsRowTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final textSecondary = AppColors.textSecondary(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: iconColor ?? textSecondary,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageStatChip extends StatelessWidget {
  const _StorageStatChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.subtle(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTheme.amountStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportJsonDialog extends StatefulWidget {
  const _ImportJsonDialog();

  @override
  State<_ImportJsonDialog> createState() => _ImportJsonDialogState();
}

class _ImportJsonDialogState extends State<_ImportJsonDialog> {
  final _controller = TextEditingController();
  String? _error;
  bool _importing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _importing = true;
    });

    try {
      final count = await ExpenseScope.read(context)
          .importJsonString(_controller.text);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(content: Text('Imported $count expenses from JSON')),
        );
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _importing = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Invalid JSON: $error';
          _importing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final danger = AppColors.danger(context);

    return AlertDialog(
      title: const Text('Import JSON'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Paste a valid smarTrack JSON backup to replace current local data.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 6,
              maxLines: 10,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
              ),
              decoration: const InputDecoration(
                hintText: '{"version": 1, "settings": {...}, "expenses": [...]}',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: danger,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _importing ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _importing ? null : _submit,
          child: Text(_importing ? 'Importing...' : 'Import'),
        ),
      ],
    );
  }
}
