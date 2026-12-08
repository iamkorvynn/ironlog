import 'package:flutter/material.dart';
import 'package:ironlog/models/exercise.dart';
import 'package:ironlog/models/exercise_progress_point.dart';
import 'package:ironlog/models/streak_info.dart';
import 'package:ironlog/models/weekly_stats.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/services/stats_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/date_utils.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/custom_bar_chart.dart';
import 'package:ironlog/widgets/custom_line_chart.dart';
import 'package:ironlog/widgets/metric_card.dart';
import 'package:ironlog/widgets/streak_banner.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final DatabaseService _db = DatabaseService();
  final StatsService _statsService = StatsService();
  final SettingsService _settingsService = SettingsService();

  List<WeeklyStats> _weeklyStats = [];
  StreakInfo _streakInfo = StreakInfo.empty;
  List<Exercise> _exercises = [];
  Exercise? _selectedExercise;
  List<ExerciseProgressPoint> _exerciseProgress = [];
  List<bool> _weekDaysActive = List.filled(7, false);
  int _thisWeekWorkoutCount = 0;
  int _avgDurationSeconds = 0;
  int _selectedWeeks = 8;
  bool _isLoading = true;

  static const List<int> _weekOptions = [4, 8, 12];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    final history = await _db.getWeeklyStatsHistory(weeks: _selectedWeeks);
    final streak = await _statsService.getStreakInfo();
    final exList = await _db.getExercises();
    final workouts = await _db.getWorkouts(limit: 50);

    final now = DateTime.now();
    final weekStart = AppDateUtils.startOfWeek(now);
    final weekEnd = AppDateUtils.endOfWeek(now);
    final daysActive = List<bool>.filled(7, false);
    int weekCount = 0;
    int totalDur = 0;

    for (final w in workouts) {
      if (!w.startTime.isBefore(weekStart) && !w.startTime.isAfter(weekEnd)) {
        final idx = (w.startTime.weekday - 1).clamp(0, 6);
        daysActive[idx] = true;
        weekCount++;
        totalDur += w.durationSeconds;
      }
    }

    Exercise? selected = _selectedExercise;
    if (selected == null || !exList.any((e) => e.id == selected!.id)) {
      selected = exList.isNotEmpty ? exList.first : null;
    }
    List<ExerciseProgressPoint> points = [];
    if (selected != null) {
      points = await _db.getExerciseProgress(selected.id);
    }

    if (!mounted) return;
    setState(() {
      _weeklyStats = history;
      _streakInfo = streak;
      _exercises = exList;
      _selectedExercise = selected;
      _exerciseProgress = points;
      _weekDaysActive = daysActive;
      _thisWeekWorkoutCount = weekCount;
      _avgDurationSeconds = weekCount > 0 ? totalDur ~/ weekCount : 0;
      _isLoading = false;
    });
  }

  Future<void> _onExerciseChanged(Exercise? ex) async {
    if (ex == null) return;
    final points = await _db.getExerciseProgress(ex.id);
    if (!mounted) return;
    setState(() {
      _selectedExercise = ex;
      _exerciseProgress = points;
    });
  }

  Future<void> _onWeeksChanged(int weeks) async {
    if (_selectedWeeks == weeks) return;
    _selectedWeeks = weeks;
    final history = await _db.getWeeklyStatsHistory(weeks: weeks);
    if (!mounted) return;
    setState(() {
      _weeklyStats = history;
    });
  }

  @override
  Widget build(BuildContext context) {
    final unit = _settingsService.weightUnit;
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final border = AppTheme.borderColor(context);
    final periodVolumeKg = _weeklyStats.fold<double>(
      0.0,
      (sum, w) => sum + w.totalVolumeKg,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Stats'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _loadStats,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 12, 0, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header & Timeframe Selector
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Progress',
                              style: AppTheme.headlineStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Strength & volume analytics',
                              style: TextStyle(fontSize: 12, color: secondary),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: AppTheme.cardColor(context),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: _weekOptions.map((w) {
                              final isSelected = w == _selectedWeeks;
                              return GestureDetector(
                                onTap: () => _onWeeksChanged(w),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.accentGold
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Text(
                                    '${w}W',
                                    style: AppTheme.numeralStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: isSelected
                                          ? AppTheme.onGold
                                          : secondary,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Streak Banner Card
                  StreakBanner(streakInfo: _streakInfo),

                  // Workouts This Week Card with M-S pill indicators
                  Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'WORKOUTS THIS WEEK',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$_thisWeekWorkoutCount sessions',
                                    style: AppTheme.numeralStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Avg Duration',
                                    style: TextStyle(
                                        fontSize: 11, color: secondary),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _avgDurationSeconds > 0
                                        ? UnitConverter.formatDuration(
                                            _avgDurationSeconds,
                                            verbal: true,
                                          )
                                        : '—',
                                    style: AppTheme.numeralStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.accentGold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: List.generate(7, (i) {
                              const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                              final active = _weekDaysActive[i];
                              return Expanded(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  child: Column(
                                    children: [
                                      Container(
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: active
                                              ? AppTheme.accentGreen
                                              : elevated,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        labels[i],
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: active
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: active
                                              ? AppTheme.accentGreen
                                              : secondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Weekly Volume Bar Chart Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Weekly Volume History',
                      style: AppTheme.headlineStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LAST $_selectedWeeks WEEKS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: secondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            UnitConverter.formatVolume(periodVolumeKg, unit),
                            style: AppTheme.numeralStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accentGold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          CustomBarChart(
                            data: _weeklyStats,
                            unit: unit,
                            height: 170,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Lifetime Metric cards
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: MetricCard(
                            title: 'Total Lifted',
                            value: UnitConverter.formatVolume(
                              _streakInfo.totalVolumeKg,
                              unit,
                            ),
                            icon: Icons.fitness_center_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: MetricCard(
                            title: 'Workouts',
                            value: '${_streakInfo.totalWorkouts}',
                            subtitle:
                                '${_streakInfo.currentWeeklyStreak} week streak',
                            icon: Icons.calendar_month_rounded,
                            iconColor: AppTheme.accentGreen,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Per-Exercise Progression
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Exercise Progression',
                          style: AppTheme.headlineStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (_exercises.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.cardColor(context),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: border),
                            ),
                            child: DropdownButton<Exercise>(
                              value: _selectedExercise,
                              underline: const SizedBox(),
                              isDense: true,
                              items: _exercises.map((e) {
                                return DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    e.name,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                );
                              }).toList(),
                              onChanged: _onExerciseChanged,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: CustomLineChart(
                        points: _exerciseProgress,
                        unit: unit,
                        height: 165,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
