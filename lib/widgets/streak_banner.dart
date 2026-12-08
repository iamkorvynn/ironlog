import 'package:flutter/material.dart';
import 'package:ironlog/models/streak_info.dart';
import 'package:ironlog/utils/app_theme.dart';

class StreakBanner extends StatelessWidget {
  final StreakInfo streakInfo;

  const StreakBanner({
    super.key,
    required this.streakInfo,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.accentGold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.local_fire_department_rounded,
                color: AppTheme.accentGold,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${streakInfo.currentWeeklyStreak} Week Streak!',
                    style: AppTheme.headlineStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${streakInfo.totalWorkouts} lifetime workouts logged',
                    style: TextStyle(
                      fontSize: 12,
                      color: secondary,
                    ),
                  ),
                ],
              ),
            ),
            if (streakInfo.longestWeeklyStreak > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.accentGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'Best: ${streakInfo.longestWeeklyStreak}w',
                  style: AppTheme.numeralStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accentGreen,
                    letterSpacing: 0,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
