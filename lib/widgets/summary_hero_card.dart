import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class SummaryHeroCard extends StatelessWidget {
  const SummaryHeroCard({
    super.key,
    required this.month,
    required this.monthTotal,
    required this.todayTotal,
    required this.todayCount,
    required this.monthlyBudget,
    required this.dailyBudget,
    required this.currency,
    required this.onTapBudget,
  });

  final DateTime month;
  final double monthTotal;
  final double todayTotal;
  final int todayCount;
  final double monthlyBudget;
  final double dailyBudget;
  final CurrencyOption currency;
  final VoidCallback onTapBudget;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasMonthlyBudget = monthlyBudget > 0;
    final ratio = hasMonthlyBudget ? monthTotal / monthlyBudget : 0.0;
    final clampedRatio = ratio.clamp(0.0, 1.0);
    final isOverMonth = hasMonthlyBudget && monthTotal > monthlyBudget;
    final percent = (ratio * 100).round();

    Color barColor = AppColors.barNormal;
    if (ratio > 1.0) {
      barColor = AppColors.barDanger;
    } else if (ratio >= 0.8) {
      barColor = AppColors.barWarning;
    }

    final monthRemaining = monthlyBudget - monthTotal;
    final hasDailyBudget = dailyBudget > 0;
    final dailyDiff = dailyBudget - todayTotal;
    final isOverDay = hasDailyBudget && dailyDiff < 0;

    final String rightLabel;
    final String rightValue;
    Color rightValueColor = Colors.white;
    if (!hasDailyBudget) {
      rightLabel = 'Daily Target';
      rightValue = 'Not set';
      rightValueColor = Colors.white.withValues(alpha: 0.78);
    } else if (isOverDay) {
      rightLabel = 'Over Today';
      rightValue = AppFormatters.currency(dailyDiff.abs(), currency);
      rightValueColor = AppColors.barDanger;
    } else {
      rightLabel = 'Left Today';
      rightValue = AppFormatters.currency(dailyDiff, currency);
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? AppColors.heroGradientDark
              : AppColors.heroGradientLight,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.brand.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -36,
              top: -42,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
            Positioned(
              left: -28,
              bottom: -52,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Spent in ${AppFormatters.monthYear(month)}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              onTap: onTapBudget,
                              borderRadius: BorderRadius.circular(999),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      hasMonthlyBudget
                                          ? Icons.tune_rounded
                                          : Icons.add_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      hasMonthlyBudget
                                          ? 'Budget ${AppFormatters.compactCurrency(monthlyBudget, currency)}'
                                          : 'Set budget',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppFormatters.currency(monthTotal, currency),
                          style: AppTheme.amountStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (hasMonthlyBudget) ...[
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            height: 8,
                            color: Colors.white.withValues(alpha: 0.2),
                            child: TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 520),
                              curve: Curves.easeOutCubic,
                              tween: Tween<double>(begin: 0, end: clampedRatio),
                              builder: (context, value, _) {
                                return FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: value,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: barColor,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isOverMonth
                                    ? '${AppFormatters.currency(monthRemaining.abs(), currency)} over budget'
                                    : '${AppFormatters.currency(monthRemaining, currency)} remaining',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: isOverMonth
                                      ? AppColors.barDanger
                                      : Colors.white.withValues(alpha: 0.9),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '$percent%',
                              style: AppTheme.amountStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: barColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  color: Colors.black.withValues(alpha: 0.18),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Today ($todayCount)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              AppFormatters.currency(todayTotal, currency),
                              style: AppTheme.amountStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rightLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              rightValue,
                              style: AppTheme.amountStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: rightValueColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
