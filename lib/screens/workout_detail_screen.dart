import 'package:flutter/material.dart';
import 'package:ironlog/models/personal_record.dart';
import 'package:ironlog/models/workout.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/confirm_dialog.dart';
import 'package:ironlog/widgets/pr_badge.dart';

class WorkoutDetailScreen extends StatefulWidget {
  final String workoutId;

  const WorkoutDetailScreen({super.key, required this.workoutId});

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  final DatabaseService _db = DatabaseService();
  final SettingsService _settingsService = SettingsService();

  Workout? _workout;
  List<PersonalRecord> _workoutPrs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWorkout();
  }

  Future<void> _loadWorkout() async {
    setState(() => _isLoading = true);
    final w = await _db.getWorkoutById(widget.workoutId);
    final allPrs = await _db.getAllPersonalRecords();
    final prs = allPrs.where((p) => p.workoutId == widget.workoutId).toList();

    if (!mounted) return;
    setState(() {
      _workout = w;
      _workoutPrs = prs;
      _isLoading = false;
    });
  }

  Future<void> _deleteWorkout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => const ConfirmDialog(
        title: 'Delete Workout',
        content:
            'Are you sure you want to delete this workout? This action cannot be undone.',
        confirmLabel: 'Delete',
        isDestructive: true,
      ),
    );

    if (confirm == true && mounted) {
      await _db.deleteWorkout(widget.workoutId);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = _settingsService.weightUnit;
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final border = AppTheme.borderColor(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_workout == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Workout not found')),
      );
    }

    final w = _workout!;
    final prExerciseIds = _workoutPrs.map((p) => p.exerciseId).toSet();

    return Scaffold(
      appBar: AppBar(
        title: Text(w.name),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppTheme.accentRed,
            ),
            tooltip: 'Delete workout',
            onPressed: _deleteWorkout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Workout Completion Summary Header Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.accentGold.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: AppTheme.accentGold,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Workout Completed',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.accentGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: elevated,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            UnitConverter.formatDate(w.startTime),
                            style: AppTheme.numeralStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.accentGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      w.name,
                      style: AppTheme.headlineStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // 3 Bento Metric Tiles
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryMetricTile(
                            label: 'Duration',
                            value: UnitConverter.formatDuration(
                              w.durationSeconds,
                              verbal: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryMetricTile(
                            label: 'Total Volume',
                            value: UnitConverter.formatVolume(
                              w.totalVolumeKg,
                              unit,
                            ),
                            valueColor: AppTheme.accentGold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryMetricTile(
                            label: 'Total Sets',
                            value: '${w.totalSets} sets',
                          ),
                        ),
                      ],
                    ),
                    if (w.notes != null && w.notes!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        w.notes!,
                        style: TextStyle(
                          fontSize: 13,
                          color: secondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Exercise Breakdown',
                  style: AppTheme.headlineStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: secondary,
                  ),
                ),
                Text(
                  '${w.exercises.length} Exercises • ${_workoutPrs.length} PRs',
                  style: TextStyle(fontSize: 12, color: secondary),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Per-exercise cards
            ...w.exercises.map((ex) {
              final hasPr = prExerciseIds.contains(ex.exerciseId);
              final bestSet = ex.bestSet;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      ex.exerciseName,
                                      style: AppTheme.headlineStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (hasPr)
                                      const PrBadge(
                                        label: 'PR',
                                        isGold: false,
                                        fontSize: 10,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: elevated,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    ex.muscleGroup,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: secondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${ex.sets.length} sets',
                            style: AppTheme.numeralStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: secondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...List.generate(ex.sets.length, (i) {
                        final s = ex.sets[i];
                        final isPrSet = hasPr && bestSet?.id == s.id;
                        return Container(
                          decoration: BoxDecoration(
                            border: i < ex.sets.length - 1
                                ? Border(
                                    bottom: BorderSide(
                                      color: border.withValues(alpha: 0.5),
                                    ),
                                  )
                                : null,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 52,
                                child: Text(
                                  'Set ${s.setOrder}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: secondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '${s.reps} × ${UnitConverter.formatWeight(s.weightKg, unit)}',
                                  style: AppTheme.numeralStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (isPrSet) ...[
                                const PrBadge(
                                  label: 'PR',
                                  isGold: false,
                                  fontSize: 10,
                                ),
                                const SizedBox(width: 8),
                              ],
                              Text(
                                '1RM ${UnitConverter.formatWeight(s.estimated1Rm, unit)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: secondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryMetricTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppTheme.borderColor(context).withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: secondary)),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTheme.numeralStyle(
              fontSize: 20,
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
