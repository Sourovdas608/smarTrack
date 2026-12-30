import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/expense_tile.dart';

enum _InsightsPeriod { week, month, year }

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  _InsightsPeriod _period = _InsightsPeriod.month;
  DateTime? _selectedMonth;
  int? _selectedYear;
  ExpenseCategory? _selectedCategory;

  DateTime _activeMonth(DateTime now) =>
      _selectedMonth ?? DateTime(now.year, now.month);

  int _activeYear(DateTime now) => _selectedYear ?? now.year;

  void _shiftPeriod(int delta, DateTime now) {
    setState(() {
      _selectedCategory = null;
      if (_period == _InsightsPeriod.month) {
        final base = _activeMonth(now);
        _selectedMonth = DateTime(base.year, base.month + delta);
      } else if (_period == _InsightsPeriod.year) {
        _selectedYear = _activeYear(now) + delta;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = ExpenseScope.of(context);
    final now = controller.now;
    final currency = controller.currency;
    final settings = controller.settings;
    final width = MediaQuery.sizeOf(context).width;
    final hPad = AppBreakpoints.horizontalPadding(width);
    final isWide = AppBreakpoints.isWide(width);
    final isKpiRow = AppBreakpoints.isInsightsRow(width);
    final showRail = AppBreakpoints.isTablet(width);

    final activeMonth = _activeMonth(now);
    final activeYear = _activeYear(now);

    final List<Expense> subset;
    final List<BarChartItem> bars;
    final double avgDivisor;
    final String avgLabel;
    final String peakLabel;
    final String peakSubtitle;
    final double? budgetLine;
    final String trendTitle;

    switch (_period) {
      case _InsightsPeriod.week:
        final days = controller.lastNDaysTotals(7, endDate: now);
        final start = days.first.date;
        final end = days.last.date;
        subset = controller.expenses.where((e) {
          final d = AppFormatters.dateOnly(e.date);
          return !d.isBefore(start) && !d.isAfter(end);
        }).toList();
        bars = days.map((d) {
          final isToday = AppFormatters.isSameDay(d.date, now);
          return BarChartItem(
            label: AppFormatters.weekdayShort(d.date),
            tooltipTitle: AppFormatters.dayHeading(d.date, now: now),
            value: d.total,
            isHighlighted: isToday,
          );
        }).toList();
        avgDivisor = 7;
        avgLabel = 'Daily Avg';
        peakLabel = 'Peak Day';
        final peak = days.reduce((a, b) => a.total >= b.total ? a : b);
        peakSubtitle =
            peak.total > 0 ? AppFormatters.shortDate(peak.date) : 'No spend';
        budgetLine = settings.dailyBudget > 0 ? settings.dailyBudget : null;
        trendTitle = 'Last 7 Days Trend';
        break;

      case _InsightsPeriod.month:
        subset = controller.expensesForMonth(activeMonth);
        final days = controller.dailyTotalsForMonth(activeMonth);
        bars = days.map((d) {
          final isToday = AppFormatters.isSameDay(d.date, now);
          return BarChartItem(
            label: '${d.date.day}',
            tooltipTitle: AppFormatters.shortDate(d.date),
            value: d.total,
            isHighlighted: isToday,
          );
        }).toList();
        final isCurrentMonth = AppFormatters.isSameMonth(activeMonth, now);
        avgDivisor = isCurrentMonth ? now.day.toDouble() : days.length.toDouble();
        avgLabel = 'Daily Avg';
        peakLabel = 'Peak Day';
        final peak = days.reduce((a, b) => a.total >= b.total ? a : b);
        peakSubtitle =
            peak.total > 0 ? AppFormatters.shortDate(peak.date) : 'No spend';
        budgetLine = settings.dailyBudget > 0 ? settings.dailyBudget : null;
        trendTitle = 'Daily Spending · ${AppFormatters.monthYear(activeMonth)}';
        break;

      case _InsightsPeriod.year:
        subset = controller.expensesForYear(activeYear);
        final months = controller.monthlyTotalsForYear(activeYear);
        bars = months.map((m) {
          final isCurrent = m.month.year == now.year && m.month.month == now.month;
          final shortName = AppFormatters.shortMonth(m.month);
          return BarChartItem(
            label: shortName.substring(0, 1),
            tooltipTitle: AppFormatters.monthYear(m.month),
            value: m.total,
            isHighlighted: isCurrent,
          );
        }).toList();
        avgDivisor = activeYear == now.year ? now.month.toDouble() : 12.0;
        avgLabel = 'Monthly Avg';
        peakLabel = 'Peak Month';
        final peak = months.reduce((a, b) => a.total >= b.total ? a : b);
        peakSubtitle =
            peak.total > 0 ? AppFormatters.shortMonth(peak.month) : 'No spend';
        budgetLine = settings.monthlyBudget > 0 ? settings.monthlyBudget : null;
        trendTitle = 'Monthly Spending · $activeYear';
        break;
    }

    final totalSpent = subset.fold<double>(0.0, (sum, e) => sum + e.amount);
    final avgValue = avgDivisor > 0 ? totalSpent / avgDivisor : 0.0;
    final breakdown = controller.categoryBreakdown(subset);
    final topCategory = breakdown.isEmpty ? null : breakdown.first;
    final peakAmount = bars.fold<double>(
      0.0,
      (maxVal, b) => b.value > maxVal ? b.value : maxVal,
    );

    final validSelected = _selectedCategory != null &&
            breakdown.any((i) => i.category == _selectedCategory)
        ? _selectedCategory
        : null;

    final kpiCards = [
      _KpiCard(
        label: 'Total Spent',
        value: AppFormatters.compactCurrency(totalSpent, currency),
        subtitle: '${subset.length} ${subset.length == 1 ? 'entry' : 'entries'}',
        icon: Icons.payments_outlined,
      ),
      _KpiCard(
        label: avgLabel,
        value: AppFormatters.compactCurrency(avgValue, currency),
        subtitle: _period == _InsightsPeriod.year ? 'Per month' : 'Per day',
        icon: Icons.show_chart_rounded,
      ),
      _KpiCard(
        label: peakLabel,
        value: AppFormatters.compactCurrency(peakAmount, currency),
        subtitle: peakSubtitle,
        icon: Icons.trending_up_rounded,
      ),
      _KpiCard(
        label: 'Top Category',
        value: topCategory?.category.shortLabel ?? '—',
        subtitle: topCategory != null
            ? '${(topCategory.share * 100).round()}% share'
            : 'No data',
        icon: topCategory?.category.icon ?? Icons.pie_chart_outline_rounded,
        accentColor: topCategory?.category.color,
      ),
    ];

    final breakdownCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Category Breakdown',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Center(
              child: CategoryDonutChart(
                items: breakdown,
                total: totalSpent,
                currency: currency,
                size: 210,
                selectedCategory: validSelected,
                onCategoryChanged: (category) {
                  setState(() => _selectedCategory = category);
                },
              ),
            ),
            const SizedBox(height: 18),
            Column(
              children: breakdown.map((item) {
                final isSelected = validSelected == item.category;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() {
                      _selectedCategory =
                          validSelected == item.category ? null : item.category;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? item.category.color.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: item.category.color,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.category.label,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(item.share * 100).round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          AppFormatters.currency(item.total, currency),
                          style: AppTheme.amountStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );

    final trendCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              trendTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Tap any bar to inspect the exact amount',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 16),
            SpendingBarChart(
              data: bars,
              currency: currency,
              budgetLine: budgetLine,
              height: 210,
              barRadius: _period == _InsightsPeriod.month ? 4 : 8,
            ),
          ],
        ),
      ),
    );

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, showRail ? 32 : 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Insights',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Analyze spending trends and category shares',
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                SegmentedButton<_InsightsPeriod>(
                  segments: const [
                    ButtonSegment(
                      value: _InsightsPeriod.week,
                      label: Text('Week'),
                    ),
                    ButtonSegment(
                      value: _InsightsPeriod.month,
                      label: Text('Month'),
                    ),
                    ButtonSegment(
                      value: _InsightsPeriod.year,
                      label: Text('Year'),
                    ),
                  ],
                  selected: {_period},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _period = selection.first;
                      _selectedCategory = null;
                    });
                  },
                ),
                if (_period != _InsightsPeriod.week)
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
                          tooltip: 'Previous period',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _shiftPeriod(-1, now),
                          icon: const Icon(Icons.chevron_left_rounded, size: 20),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            _period == _InsightsPeriod.month
                                ? AppFormatters.monthYear(activeMonth)
                                : '$activeYear',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next period',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _shiftPeriod(1, now),
                          icon: const Icon(Icons.chevron_right_rounded, size: 20),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            if (isKpiRow)
              Row(
                children: List.generate(kpiCards.length, (index) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: index == kpiCards.length - 1 ? 0 : 12,
                      ),
                      child: kpiCards[index],
                    ),
                  );
                }),
              )
            else
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: kpiCards[0]),
                      const SizedBox(width: 12),
                      Expanded(child: kpiCards[1]),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: kpiCards[2]),
                      const SizedBox(width: 12),
                      Expanded(child: kpiCards[3]),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: 18),
            if (subset.isEmpty)
              const Card(
                child: EmptyStateView(
                  icon: Icons.pie_chart_outline_rounded,
                  title: 'No data for this period',
                  subtitle:
                      'Try switching to another month or year, or add a new expense.',
                ),
              )
            else if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: breakdownCard),
                  const SizedBox(width: 18),
                  Expanded(flex: 6, child: trendCard),
                ],
              )
            else ...[
              breakdownCard,
              const SizedBox(height: 18),
              trendCard,
            ],
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.accentColor,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textSecondary = AppColors.textSecondary(context);
    final iconColor = accentColor ?? scheme.primary;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.border(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, size: 17, color: iconColor),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppTheme.amountStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.5,
                color: textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
