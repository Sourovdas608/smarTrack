import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showExpenseEditor(
  BuildContext context, {
  Expense? expense,
  ExpenseCategory? initialCategory,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final isTablet = AppBreakpoints.isTablet(width);

  if (isTablet) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 540,
              maxHeight: 760,
            ),
            child: ExpenseEditorForm(
              expense: expense,
              initialCategory: initialCategory,
              isDialog: true,
            ),
          ),
        );
      },
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.92;
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: ExpenseEditorForm(
            expense: expense,
            initialCategory: initialCategory,
            isDialog: false,
          ),
        ),
      );
    },
  );
}

class ExpenseEditorForm extends StatefulWidget {
  const ExpenseEditorForm({
    super.key,
    this.expense,
    this.initialCategory,
    required this.isDialog,
  });

  final Expense? expense;
  final ExpenseCategory? initialCategory;
  final bool isDialog;

  @override
  State<ExpenseEditorForm> createState() => _ExpenseEditorFormState();
}

class _ExpenseEditorFormState extends State<ExpenseEditorForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;

  late ExpenseCategory _category;
  late PaymentMethod _paymentMethod;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  bool _initialized = false;

  bool get _isEditing => widget.expense != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final existing = widget.expense;
    final refNow = ExpenseScope.read(context).now;

    _amountController = TextEditingController(
      text: existing != null
          ? (existing.amount % 1 == 0
              ? existing.amount.toStringAsFixed(0)
              : existing.amount.toStringAsFixed(2))
          : '',
    );
    _titleController = TextEditingController(text: existing?.title ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');

    _category = existing?.category ??
        widget.initialCategory ??
        ExpenseCategory.food;
    _paymentMethod = existing?.paymentMethod ?? PaymentMethod.card;
    final initialDateTime = existing?.date ?? refNow;
    _selectedDate = DateTime(
      initialDateTime.year,
      initialDateTime.month,
      initialDateTime.day,
    );
    _selectedTime = TimeOfDay.fromDateTime(initialDateTime);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  DateTime get _combinedDateTime => DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

  Future<void> _pickDate() async {
    final now = ExpenseScope.read(context).now;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year, now.month, now.day).add(
        const Duration(days: 365),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final controller = ExpenseScope.read(context);
    final amount = double.parse(_amountController.text.trim());
    final title = _titleController.text.trim();
    final note = _noteController.text.trim();
    final date = _combinedDateTime;

    if (_isEditing) {
      await controller.updateExpense(
        widget.expense!.copyWith(
          title: title,
          amount: amount,
          category: _category,
          date: date,
          paymentMethod: _paymentMethod,
          note: note,
        ),
      );
    } else {
      await controller.addExpense(
        title: title,
        amount: amount,
        category: _category,
        date: date,
        paymentMethod: _paymentMethod,
        note: note,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final existing = widget.expense;
    if (existing == null) return;

    final controller = ExpenseScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final removed = await controller.deleteExpense(existing.id);
    if (mounted) {
      navigator.pop();
    }
    if (removed != null) {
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
  }

  @override
  Widget build(BuildContext context) {
    final controller = ExpenseScope.of(context);
    final currency = controller.currency;
    final scheme = Theme.of(context).colorScheme;
    final textSecondary = AppColors.textSecondary(context);
    final danger = AppColors.danger(context);

    return Column(
      mainAxisSize: widget.isDialog ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (!widget.isDialog)
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 2),
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border(context),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _isEditing ? 'Edit Expense' : 'Add Expense',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (_isEditing)
                IconButton(
                  tooltip: 'Delete expense',
                  onPressed: _delete,
                  icon: Icon(Icons.delete_outline_rounded, color: danger),
                ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Amount',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _amountController,
                    autofocus: !_isEditing,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    style: AppTheme.amountStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      prefixText: '${currency.symbol} ',
                      prefixStyle: AppTheme.amountStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                      ),
                      hintText: '0.00',
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      final parsed = double.tryParse(trimmed);
                      if (parsed == null || parsed <= 0) {
                        return 'Enter an amount greater than 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Title',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'e.g., Coffee, Lunch, Bus ticket',
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Enter a title for this expense';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Category',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ExpenseCategory.values.map((category) {
                      final selected = _category == category;
                      return ChoiceChip(
                        showCheckmark: false,
                        selected: selected,
                        avatar: Icon(
                          category.icon,
                          size: 16,
                          color: selected
                              ? category.color
                              : textSecondary,
                        ),
                        label: Text(category.shortLabel),
                        selectedColor: category.color.withValues(alpha: 0.16),
                        side: BorderSide(
                          color: selected
                              ? category.color.withValues(alpha: 0.55)
                              : AppColors.border(context),
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? scheme.onSurface : textSecondary,
                        ),
                        onSelected: (_) => setState(() => _category = category),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Date & Time',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(
                            Icons.calendar_today_rounded,
                            size: 17,
                          ),
                          label: Text(
                            AppFormatters.shortDate(_selectedDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(
                            Icons.schedule_rounded,
                            size: 17,
                          ),
                          label: Text(
                            AppFormatters.timeOnly(_combinedDateTime),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Payment Method',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PaymentMethod.values.map((method) {
                      final selected = _paymentMethod == method;
                      return ChoiceChip(
                        showCheckmark: false,
                        selected: selected,
                        avatar: Icon(
                          method.icon,
                          size: 16,
                          color: selected ? scheme.primary : textSecondary,
                        ),
                        label: Text(method.label),
                        onSelected: (_) =>
                            setState(() => _paymentMethod = method),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Note (optional)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _noteController,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 1,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Add a short note or location',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded, size: 19),
              label: Text(_isEditing ? 'Save Changes' : 'Save Expense'),
            ),
          ),
        ),
      ],
    );
  }
}
