import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class BarChartItem {
  const BarChartItem({
    required this.label,
    required this.tooltipTitle,
    required this.value,
    this.isHighlighted = false,
  });

  final String label;
  final String tooltipTitle;
  final double value;
  final bool isHighlighted;
}

class SpendingBarChart extends StatefulWidget {
  const SpendingBarChart({
    super.key,
    required this.data,
    required this.currency,
    this.budgetLine,
    this.height = 180,
    this.barRadius = 8,
  });

  final List<BarChartItem> data;
  final CurrencyOption currency;
  final double? budgetLine;
  final double height;
  final double barRadius;

  @override
  State<SpendingBarChart> createState() => _SpendingBarChartState();
}

class _SpendingBarChartState extends State<SpendingBarChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant SpendingBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null && _selectedIndex! >= widget.data.length) {
      _selectedIndex = null;
    } else if (oldWidget.data.length != widget.data.length) {
      _selectedIndex = null;
    }
  }

  int? get _activeIndex {
    if (_selectedIndex != null && _selectedIndex! < widget.data.length) {
      return _selectedIndex;
    }
    for (var i = widget.data.length - 1; i >= 0; i--) {
      if (widget.data[i].isHighlighted) {
        return i;
      }
    }
    return widget.data.isEmpty ? null : widget.data.length - 1;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return SizedBox(height: widget.height);
    }

    final scheme = Theme.of(context).colorScheme;
    final subtle = AppColors.subtle(context);
    final textSecondary = AppColors.textSecondary(context);
    final danger = AppColors.danger(context);

    var maxData = 0.0;
    for (final item in widget.data) {
      if (item.value > maxData) {
        maxData = item.value;
      }
    }
    final hasBudget = widget.budgetLine != null && widget.budgetLine! > 0;
    final budgetValue = hasBudget ? widget.budgetLine! : 0.0;
    final scaleMax = math.max(math.max(maxData, budgetValue) * 1.18, 10.0);

    final activeIdx = _activeIndex;
    final activeItem = activeIdx != null ? widget.data[activeIdx] : null;
    final activeIsOver =
        activeItem != null && hasBudget && activeItem.value > budgetValue;

    final double barWidth;
    if (widget.data.length > 20) {
      barWidth = 6;
    } else if (widget.data.length > 10) {
      barWidth = 14;
    } else {
      barWidth = 24;
    }

    final sparseLabels = widget.data.length > 14;
    const labelHeight = 22.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (activeItem != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: activeIsOver ? danger : scheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    activeItem.tooltipTitle,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppFormatters.currency(activeItem.value, widget.currency),
                  style: AppTheme.amountStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: activeIsOver ? danger : scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final plotHeight =
                  math.max(40.0, constraints.maxHeight - labelHeight);
              final budgetY = hasBudget
                  ? plotHeight * (1 - (budgetValue / scaleMax).clamp(0.0, 1.0))
                  : null;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  if (budgetY != null) ...[
                    Positioned(
                      left: 0,
                      right: 0,
                      top: budgetY,
                      child: CustomPaint(
                        size: Size(constraints.maxWidth, 2),
                        painter: _DashedLinePainter(
                          color: textSecondary.withValues(alpha: 0.45),
                          dashWidth: 4,
                          dashGap: 4,
                          strokeWidth: 1.2,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: math.max(0, budgetY - 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surface.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          AppFormatters.compactCurrency(
                            budgetValue,
                            widget.currency,
                          ),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(widget.data.length, (index) {
                      final item = widget.data[index];
                      final isSelected = index == activeIdx;
                      final isOver = hasBudget && item.value > budgetValue;
                      final targetHeight = item.value <= 0
                          ? 4.0
                          : math.max(
                              6.0,
                              (item.value / scaleMax).clamp(0.0, 1.0) *
                                  plotHeight,
                            );

                      final Color barColor;
                      if (item.value <= 0) {
                        barColor = isSelected
                            ? textSecondary.withValues(alpha: 0.45)
                            : subtle;
                      } else if (isOver) {
                        barColor = isSelected
                            ? danger
                            : danger.withValues(alpha: 0.55);
                      } else if (isSelected) {
                        barColor = scheme.primary;
                      } else if (item.isHighlighted) {
                        barColor = scheme.primary.withValues(alpha: 0.65);
                      } else {
                        barColor = scheme.primary.withValues(alpha: 0.28);
                      }

                      final showLabel = !sparseLabels ||
                          index == 0 ||
                          index == widget.data.length - 1 ||
                          (index + 1) % 5 == 0;

                      final durationMs =
                          360 + (index * 18).clamp(0, 260);

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            setState(() {
                              _selectedIndex =
                                  _selectedIndex == index ? null : index;
                            });
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: plotHeight,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: TweenAnimationBuilder<double>(
                                    key: ValueKey(
                                      'bar-${widget.data.length}-$index',
                                    ),
                                    duration:
                                        Duration(milliseconds: durationMs),
                                    curve: Curves.easeOutCubic,
                                    tween: Tween<double>(
                                      begin: 0,
                                      end: targetHeight,
                                    ),
                                    builder: (context, h, _) {
                                      return AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        width: barWidth,
                                        height: h,
                                        decoration: BoxDecoration(
                                          color: barColor,
                                          borderRadius: BorderRadius.circular(
                                            widget.barRadius,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: labelHeight,
                                child: Center(
                                  child: showLabel
                                      ? Text(
                                          item.label,
                                          style: TextStyle(
                                            fontSize: sparseLabels ? 10 : 11,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? scheme.onSurface
                                                : textSecondary,
                                          ),
                                          maxLines: 1,
                                          softWrap: false,
                                          overflow: TextOverflow.visible,
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter({
    required this.color,
    required this.dashWidth,
    required this.dashGap,
    required this.strokeWidth,
  });

  final Color color;
  final double dashWidth;
  final double dashGap;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      final endX = math.min(x + dashWidth, size.width);
      canvas.drawLine(Offset(x, y), Offset(endX, y), paint);
      x += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dashWidth != dashWidth ||
      oldDelegate.dashGap != dashGap ||
      oldDelegate.strokeWidth != strokeWidth;
}

class CategoryDonutChart extends StatefulWidget {
  const CategoryDonutChart({
    super.key,
    required this.items,
    required this.total,
    required this.currency,
    this.size = 210,
    this.selectedCategory,
    this.onCategoryChanged,
  });

  final List<CategoryTotal> items;
  final double total;
  final CurrencyOption currency;
  final double size;
  final ExpenseCategory? selectedCategory;
  final ValueChanged<ExpenseCategory?>? onCategoryChanged;

  @override
  State<CategoryDonutChart> createState() => _CategoryDonutChartState();
}

class _CategoryDonutChartState extends State<CategoryDonutChart> {
  ExpenseCategory? _internalSelected;

  ExpenseCategory? get _selected =>
      widget.onCategoryChanged != null
          ? widget.selectedCategory
          : _internalSelected;

  void _setSelected(ExpenseCategory? category) {
    if (widget.onCategoryChanged != null) {
      widget.onCategoryChanged!(category);
    } else {
      setState(() => _internalSelected = category);
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.items.isEmpty) return;

    final center = Offset(widget.size / 2, widget.size / 2);
    final delta = details.localPosition - center;
    final distance = delta.distance;

    if (distance < widget.size * 0.25) {
      _setSelected(null);
      return;
    }
    if (distance > widget.size * 0.52) {
      return;
    }

    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) {
      angle += math.pi * 2;
    }

    var cumulative = 0.0;
    for (final item in widget.items) {
      cumulative += item.share * math.pi * 2;
      if (angle <= cumulative) {
        _setSelected(_selected == item.category ? null : item.category);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = AppColors.textSecondary(context);
    final subtle = AppColors.subtle(context);
    final selectedItem = _selected == null
        ? null
        : widget.items.where((i) => i.category == _selected).firstOrNull;

    return GestureDetector(
      onTapUp: _handleTapUp,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 560),
          curve: Curves.easeOutCubic,
          tween: Tween<double>(begin: 0, end: 1),
          builder: (context, progress, _) {
            return CustomPaint(
              painter: _DonutPainter(
                items: widget.items,
                selectedCategory: selectedItem?.category,
                progress: progress,
                trackColor: subtle,
              ),
              child: Center(
                child: SizedBox(
                  width: widget.size * 0.54,
                  child: selectedItem == null
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Total',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                AppFormatters.compactCurrency(
                                  widget.total,
                                  widget.currency,
                                ),
                                style: AppTheme.amountStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${widget.items.length} ${widget.items.length == 1 ? 'category' : 'categories'}',
                              style: TextStyle(
                                fontSize: 11,
                                color: textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              selectedItem.category.icon,
                              size: 20,
                              color: selectedItem.category.color,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              selectedItem.category.shortLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                AppFormatters.compactCurrency(
                                  selectedItem.total,
                                  widget.currency,
                                ),
                                style: AppTheme.amountStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${(selectedItem.share * 100).round()}%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: selectedItem.category.color,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.items,
    required this.selectedCategory,
    required this.progress,
    required this.trackColor,
  });

  final List<CategoryTotal> items;
  final ExpenseCategory? selectedCategory;
  final double progress;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseStroke = size.shortestSide * 0.115;
    final radius = (size.shortestSide - baseStroke * 1.32) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = baseStroke
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    if (items.isEmpty) return;

    final gap = items.length > 1 ? 0.032 : 0.0;
    var startAngle = -math.pi / 2;
    final totalSweep = math.pi * 2 * progress;
    var consumed = 0.0;

    for (final item in items) {
      final rawSweep = item.share * math.pi * 2;
      if (consumed >= totalSweep) break;
      final available = math.min(rawSweep, totalSweep - consumed);
      final sweep = math.max(0.0, available - gap);
      final isSelected = selectedCategory == item.category;
      final hasSelection = selectedCategory != null;

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt
        ..strokeWidth = isSelected ? baseStroke * 1.24 : baseStroke
        ..color = hasSelection && !isSelected
            ? item.category.color.withValues(alpha: 0.25)
            : item.category.color;

      if (sweep > 0.001) {
        canvas.drawArc(
          rect,
          startAngle + (items.length > 1 ? gap / 2 : 0),
          sweep,
          false,
          paint,
        );
      }

      startAngle += rawSweep;
      consumed += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.items != items ||
      oldDelegate.selectedCategory != selectedCategory ||
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor;
}
