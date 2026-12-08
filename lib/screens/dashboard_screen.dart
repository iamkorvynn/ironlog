import 'package:flutter/material.dart';
import 'package:ironlog/models/personal_record.dart';
import 'package:ironlog/models/workout.dart';
import 'package:ironlog/models/workout_summary.dart';
import 'package:ironlog/screens/active_workout_screen.dart';
import 'package:ironlog/screens/workout_detail_screen.dart';
import 'package:ironlog/services/active_workout_service.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/services/stats_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/date_utils.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/metric_card.dart';
import 'package:ironlog/widgets/pr_badge.dart';
import 'package:ironlog/widgets/rest_day_card.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateToTab;

  const DashboardScreen({super.key, required this.onNavigateToTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseService _db = DatabaseService();
  final StatsService _statsService = StatsService();
  final SettingsService _settingsService = SettingsService();
  final ActiveWorkoutService _activeWorkoutService = ActiveWorkoutService();

  WorkoutSummary? _summary;
  List<PersonalRecord> _recentPrs = [];
  List<double> _dailyWeekVolumeKg = List.filled(7, 0.0);
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    _activeWorkoutService.addListener(_onActiveWorkoutChanged);
    _settingsService.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    _activeWorkoutService.removeListener(_onActiveWorkoutChanged);
    _settingsService.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onActiveWorkoutChanged() => setState(() {});
  void _onSettingsChanged() => setState(() {});

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final summary = await _statsService.getDashboardSummary();
    final allPrs = await _db.getAllPersonalRecords();
    final workouts = await _db.getWorkouts(limit: 50);

    final now = DateTime.now();
    final weekStart = AppDateUtils.startOfWeek(now);
    final weekEnd = AppDateUtils.endOfWeek(now);
    final daily = List<double>.filled(7, 0.0);

    for (final w in workouts) {
      if (!w.startTime.isBefore(weekStart) && !w.startTime.isAfter(weekEnd)) {
        final dayIdx = (w.startTime.weekday - 1).clamp(0, 6);
        daily[dayIdx] += w.totalVolumeKg;
      }
    }

    if (!mounted) return;
    setState(() {
      _summary = summary;
      _recentPrs = allPrs.take(5).toList();
      _dailyWeekVolumeKg = daily;
      _isLoading = false;
    });
  }

  void _startNewWorkout() {
    _activeWorkoutService.startWorkout();
    Navigator.of(context)
        .push(
          MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
        )
        .then((_) => _loadData());
  }

  @override
  Widget build(BuildContext context) {
    final unit = _settingsService.weightUnit;
    final hasActive = _activeWorkoutService.hasActiveWorkout;
    final secondary = AppTheme.secondaryTextColor(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.accentGold.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.fitness_center_rounded,
                color: AppTheme.accentGold,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text('IronLog'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => widget.onNavigateToTab(4),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Weekly Volume Card with 7-day sparkline
                    _WeeklyVolumeHeroCard(
                      volumeKg: _summary?.thisWeekVolumeKg ?? 0.0,
                      workoutCount: _summary?.thisWeekWorkouts ?? 0,
                      dailyVolumeKg: _dailyWeekVolumeKg,
                      unit: unit,
                    ),

                    const SizedBox(height: 10),

                    // Prominent Gold CTA or Active Workout Resume Banner
                    if (hasActive)
                      _ActiveResumeBanner(
                        workoutName:
                            _activeWorkoutService.activeWorkout?.name ??
                                'Workout in Progress',
                        elapsedSeconds: _activeWorkoutService.elapsedSeconds,
                        onResume: () {
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) => const ActiveWorkoutScreen(),
                                ),
                              )
                              .then((_) => _loadData());
                        },
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: _startNewWorkout,
                            icon: const Icon(Icons.play_arrow_rounded, size: 26),
                            label: Text(
                              'START WORKOUT',
                              style: AppTheme.headlineStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.onGold,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 10),

                    // Consistency & PR count row
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: MetricCard(
                              title: 'Consistency',
                              value:
                                  '${_summary?.activeStreakWeeks ?? 0} Wks',
                              subtitle:
                                  '${_summary?.totalPrsCount ?? 0} PRs broken',
                              icon: Icons.local_fire_department_rounded,
                              iconColor: AppTheme.accentGold,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: MetricCard(
                              title: 'This Week',
                              value: '${_summary?.thisWeekWorkouts ?? 0}',
                              subtitle: 'sessions logged',
                              icon: Icons.calendar_today_rounded,
                              iconColor: AppTheme.accentGreen,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Last Workout Summary Card
                    if (_summary?.lastWorkout != null)
                      _LastWorkoutSummaryCard(
                        workout: _summary!.lastWorkout!,
                        unit: unit,
                        onViewHistory: () => widget.onNavigateToTab(1),
                        onTap: () {
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) => WorkoutDetailScreen(
                                    workoutId: _summary!.lastWorkout!.id,
                                  ),
                                ),
                              )
                              .then((_) => _loadData());
                        },
                      )
                    else
                      Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppTheme.elevatedSurfaceColor(context),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.history_rounded,
                                  color: secondary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Last Workout',
                                      style: AppTheme.headlineStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'No workouts yet. Tap "START WORKOUT" above to log your first session.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: secondary,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Next Suggested Rest Day Card
                    if (_summary != null)
                      RestDayCard(advice: _summary!.restDayAdvice),

                    // Latest PRs section
                    if (_recentPrs.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Latest PRs',
                              style: AppTheme.headlineStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextButton(
                              onPressed: () => widget.onNavigateToTab(2),
                              child: const Text('View All'),
                            ),
                          ],
                        ),
                      ),
                      ..._recentPrs.take(3).map((pr) {
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const PrBadge(
                                            label: 'NEW PR',
                                            isGold: false,
                                            fontSize: 10,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            UnitConverter.formatRelativeDate(
                                                pr.achievedAt),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${pr.exerciseName} · ${UnitConverter.formatWeight(pr.value, unit)} × ${pr.reps}',
                                        style: AppTheme.headlineStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentGreen
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.bolt_rounded,
                                    color: AppTheme.accentGreen,
                                    size: 24,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _WeeklyVolumeHeroCard extends StatelessWidget {
  final double volumeKg;
  final int workoutCount;
  final List<double> dailyVolumeKg;
  final String unit;

  const _WeeklyVolumeHeroCard({
    required this.volumeKg,
    required this.workoutCount,
    required this.dailyVolumeKg,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final displayVol = UnitConverter.displayWeight(volumeKg, unit);
    final formattedNum = _formatIntWithCommas(displayVol.round());

    double maxDay = 0.0;
    for (final v in dailyVolumeKg) {
      if (v > maxDay) maxDay = v;
    }

    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final todayIdx = DateTime.now().weekday - 1;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'This Week Vol',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: secondary,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.trending_up_rounded,
                        size: 14,
                        color: AppTheme.accentGold,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$workoutCount workouts',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accentGold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formattedNum,
                  style: AppTheme.numeralStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$unit lifted',
                  style: AppTheme.headlineStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // 7-day sparkline bars (M T W T F S S)
            SizedBox(
              height: 68,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (i) {
                  final v = dailyVolumeKg[i];
                  final ratio = maxDay > 0 && v > 0
                      ? (v / maxDay).clamp(0.22, 1.0)
                      : 0.14;
                  final hasVol = v > 0;
                  final isToday = i == todayIdx;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: 46 * ratio,
                            decoration: BoxDecoration(
                              color: hasVol
                                  ? (isToday
                                      ? AppTheme.accentGold
                                      : AppTheme.accentGold
                                          .withValues(alpha: 0.72))
                                  : elevated,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dayLabels[i],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  isToday ? FontWeight.w700 : FontWeight.w500,
                              color: isToday ? AppTheme.accentGold : secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatIntWithCommas(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _ActiveResumeBanner extends StatelessWidget {
  final String workoutName;
  final int elapsedSeconds;
  final VoidCallback onResume;

  const _ActiveResumeBanner({
    required this.workoutName,
    required this.elapsedSeconds,
    required this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.accentGold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accentGold, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.play_circle_fill_rounded,
            color: AppTheme.accentGold,
            size: 34,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workoutName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Elapsed: ${UnitConverter.formatDuration(elapsedSeconds)}',
                  style: AppTheme.numeralStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accentGold,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: onResume,
            child: const Text('Resume'),
          ),
        ],
      ),
    );
  }
}

class _LastWorkoutSummaryCard extends StatelessWidget {
  final Workout workout;
  final String unit;
  final VoidCallback onTap;
  final VoidCallback onViewHistory;

  const _LastWorkoutSummaryCard({
    required this.workout,
    required this.unit,
    required this.onTap,
    required this.onViewHistory,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Last Workout · ${UnitConverter.formatRelativeDate(workout.startTime)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: secondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          workout.name,
                          style: AppTheme.headlineStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onViewHistory,
                    child: const Text('History'),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: elevated,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _BentoTile(
                      label: 'Duration',
                      value: UnitConverter.formatDuration(
                        workout.durationSeconds,
                        verbal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BentoTile(
                      label: 'Total Sets',
                      value: '${workout.totalSets} sets',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BentoTile(
                      label: 'Volume',
                      value: UnitConverter.formatVolume(
                          workout.totalVolumeKg, unit),
                      valueColor: AppTheme.accentGold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BentoTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _BentoTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: secondary),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppTheme.numeralStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
