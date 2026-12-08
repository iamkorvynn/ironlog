import 'package:flutter/material.dart';
import 'package:ironlog/models/weekly_stats.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';

class CustomBarChart extends StatelessWidget {
  final List<WeeklyStats> data;
  final String unit;
  final double height;

  const CustomBarChart({
    super.key,
    required this.data,
    required this.unit,
    this.height = 180,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    final border = AppTheme.borderColor(context);

    if (data.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'No volume data yet',
            style: TextStyle(color: secondary),
          ),
        ),
      );
    }

    double maxVal = 0.0;
    for (final d in data) {
      final disp = UnitConverter.displayWeight(d.totalVolumeKg, unit);
      if (disp > maxVal) maxVal = disp;
    }
    if (maxVal == 0) maxVal = 100;

    final barMaxHeight = (height - 46).clamp(40.0, 400.0);

    return SizedBox(
      height: height,
      child: Stack(
        children: [
          // Subtle horizontal gridlines
          Positioned.fill(
            bottom: 24,
            top: 18,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                3,
                (_) => Divider(
                  height: 1,
                  thickness: 1,
                  color: border.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: data.map((d) {
              final val = UnitConverter.displayWeight(d.totalVolumeKg, unit);
              final ratio = val <= 0 ? 0.08 : (val / maxVal).clamp(0.08, 1.0);
              final isCurrent = d == data.last;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (val > 0)
                        Text(
                          val >= 1000
                              ? '${(val / 1000).toStringAsFixed(1)}k'
                              : val.toStringAsFixed(0),
                          style: AppTheme.numeralStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isCurrent ? AppTheme.accentGold : secondary,
                            letterSpacing: 0,
                          ),
                        )
                      else
                        const SizedBox(height: 12),
                      const SizedBox(height: 4),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 28),
                        height: barMaxHeight * ratio,
                        decoration: BoxDecoration(
                          color: val <= 0
                              ? AppTheme.accentGold.withValues(alpha: 0.16)
                              : (isCurrent
                                  ? AppTheme.accentGold
                                  : AppTheme.accentGold.withValues(alpha: 0.55)),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${d.weekStart.month}/${d.weekStart.day}',
                        style: TextStyle(
                          fontSize: 10,
                          color: isCurrent ? AppTheme.accentGold : secondary,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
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
    );
  }
}
