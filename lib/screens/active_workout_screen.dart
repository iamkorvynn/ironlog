import 'package:flutter/material.dart';
import 'package:ironlog/models/personal_record.dart';
import 'package:ironlog/models/workout_exercise.dart';
import 'package:ironlog/screens/select_exercise_modal.dart';
import 'package:ironlog/services/active_workout_service.dart';
import 'package:ironlog/services/rest_timer_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/confirm_dialog.dart';
import 'package:ironlog/widgets/rest_timer_sheet.dart';
import 'package:ironlog/widgets/set_row_widget.dart';

class ActiveWorkoutScreen extends StatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  final ActiveWorkoutService _service = ActiveWorkoutService();
  final SettingsService _settingsService = SettingsService();
  final RestTimerService _timerService = RestTimerService();

  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: _service.activeWorkout?.name ?? 'Workout',
    );
    _service.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceUpdate);
    _titleController.dispose();
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _openAddExerciseModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SelectExerciseModal(
        onExerciseSelected: (ex) {
          _service.addExercise(ex);
        },
      ),
    );
  }

  void _openTimerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RestTimerSheet(timerService: _timerService),
    );
  }

  Future<void> _cancelWorkout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => const ConfirmDialog(
        title: 'Discard Workout',
        content:
            'Are you sure you want to discard this workout? All progress will be lost.',
        confirmLabel: 'Discard',
        isDestructive: true,
      ),
    );

    if (confirm == true && mounted) {
      _service.cancelWorkout();
      Navigator.of(context).pop();
    }
  }

  Future<void> _finishWorkout() async {
    final workout = _service.activeWorkout;
    if (workout == null) return;

    if (workout.calculateTotalSets() == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete at least one set before finishing.'),
        ),
      );
      return;
    }

    final newPrs = await _service.finishWorkout();

    if (mounted) {
      if (newPrs.isNotEmpty) {
        await _showPrCelebrationDialog(newPrs);
      }
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _showPrCelebrationDialog(List<PersonalRecord> prs) async {
    final unit = _settingsService.weightUnit;
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.emoji_events_rounded, color: AppTheme.accentGold),
            const SizedBox(width: 8),
            Text(
              'PRs Broken!',
              style: AppTheme.headlineStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: prs.map((pr) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.accentGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '${pr.exerciseName}: ${UnitConverter.formatWeight(pr.value, unit)} (${pr.recordTypeLabel})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accentGreen,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Awesome!'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workout = _service.activeWorkout;
    final unit = _settingsService.weightUnit;
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final border = AppTheme.borderColor(context);

    if (workout == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Active Workout')),
        body: const Center(child: Text('No active workout session.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _titleController,
          style: AppTheme.headlineStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
          decoration: const InputDecoration(
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (val) => _service.updateWorkoutName(val),
        ),
        actions: [
          // Live elapsed timer pill
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: elevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.accentGreen,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  UnitConverter.formatDuration(_service.elapsedSeconds),
                  style: AppTheme.numeralStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.timer_outlined, color: AppTheme.accentGold),
            tooltip: 'Rest timer',
            onPressed: _openTimerSheet,
          ),
          TextButton(
            onPressed: _cancelWorkout,
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppTheme.accentRed,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Prominent Rest Timer Chip (always visible & interactive)
            _RestTimerChip(
              timerService: _timerService,
              defaultRestSeconds: _settingsService.defaultRestSeconds,
              totalVolumeText: UnitConverter.formatVolume(
                workout.calculateTotalVolume(),
                unit,
              ),
              onTapChip: _openTimerSheet,
            ),

            const SizedBox(height: 16),

            if (workout.exercises.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.fitness_center_rounded,
                        size: 38,
                        color: AppTheme.accentGold,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Ready to Lift',
                        style: AppTheme.headlineStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Add an exercise below to start logging sets, reps, and weights.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: secondary),
                      ),
                    ],
                  ),
                ),
              ),

            // Exercise Cards
            ...workout.exercises.map((we) {
              return _ActiveExerciseCard(
                workoutExercise: we,
                unit: unit,
                onRemoveExercise: () => _service.removeExercise(we.id),
                onAddSet: () => _service.addSet(we.id),
                onUpdateSet: (setId, updatedSet) {
                  _service.updateSet(
                    we.id,
                    setId,
                    weightKg: updatedSet.weightKg,
                    reps: updatedSet.reps,
                  );
                },
                onToggleSet: (setId) =>
                    _service.toggleSetCompleted(we.id, setId),
                onRemoveSet: (setId) => _service.removeSet(we.id, setId),
              );
            }),

            const SizedBox(height: 12),
            // Large Add Exercise button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton.icon(
                onPressed: _openAddExerciseModal,
                icon: const Icon(
                  Icons.add_rounded,
                  size: 24,
                  color: AppTheme.accentGold,
                ),
                label: const Text('Add Exercise'),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            border: Border(top: BorderSide(color: border)),
          ),
          child: SizedBox(
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _finishWorkout,
              icon: const Icon(Icons.done_all_rounded, size: 22),
              label: Text(
                'FINISH WORKOUT',
                style: AppTheme.headlineStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.onGold,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RestTimerChip extends StatelessWidget {
  final RestTimerService timerService;
  final int defaultRestSeconds;
  final String totalVolumeText;
  final VoidCallback onTapChip;

  const _RestTimerChip({
    required this.timerService,
    required this.defaultRestSeconds,
    required this.totalVolumeText,
    required this.onTapChip,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final border = AppTheme.borderColor(context);

    return AnimatedBuilder(
      animation: timerService,
      builder: (context, _) {
        final state = timerService.state;
        final isRunning = timerService.isRunning;

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTapChip,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: elevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isRunning
                    ? AppTheme.accentGold.withValues(alpha: 0.55)
                    : border,
                width: isRunning ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.timer_rounded,
                  color: AppTheme.accentGold,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRunning ? 'REST' : 'REST TIMER · VOL $totalVolumeText',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: secondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        isRunning
                            ? state.formattedRemaining
                            : UnitConverter.formatDuration(defaultRestSeconds),
                        style: AppTheme.numeralStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.accentGold,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isRunning) ...[
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () => timerService.addSeconds(15),
                      child: Text(
                        '+15s',
                        style: AppTheme.numeralStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor:
                            AppTheme.accentGold.withValues(alpha: 0.16),
                        minimumSize: const Size(64, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => timerService.stop(),
                      child: const Text('Skip'),
                    ),
                  ),
                ] else
                  SizedBox(
                    height: 48,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor:
                            AppTheme.accentGold.withValues(alpha: 0.16),
                        minimumSize: const Size(76, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => timerService.start(defaultRestSeconds),
                      child: const Text('Start'),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActiveExerciseCard extends StatelessWidget {
  final WorkoutExercise workoutExercise;
  final String unit;
  final VoidCallback onRemoveExercise;
  final VoidCallback onAddSet;
  final void Function(String setId, dynamic updatedSet) onUpdateSet;
  final ValueChanged<String> onToggleSet;
  final ValueChanged<String> onRemoveSet;

  const _ActiveExerciseCard({
    required this.workoutExercise,
    required this.unit,
    required this.onRemoveExercise,
    required this.onAddSet,
    required this.onUpdateSet,
    required this.onToggleSet,
    required this.onRemoveSet,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);

    double topWeightKg = 0.0;
    for (final s in workoutExercise.sets) {
      if (s.weightKg > topWeightKg) topWeightKg = s.weightKg;
    }
    final displayWeight = UnitConverter.displayWeight(topWeightKg, unit);
    final weightStr = displayWeight % 1 == 0
        ? displayWeight.toStringAsFixed(0)
        : displayWeight.toStringAsFixed(1);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Exercise header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workoutExercise.muscleGroup.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accentGold,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        workoutExercise.exerciseName,
                        style: AppTheme.headlineStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: secondary),
                    tooltip: 'Remove exercise',
                    onPressed: onRemoveExercise,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Big weight display + set count badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  weightStr,
                  style: AppTheme.numeralStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  unit,
                  style: AppTheme.headlineStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: secondary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: elevated,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${workoutExercise.sets.length} ${workoutExercise.sets.length == 1 ? 'set' : 'sets'}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: secondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Column headers
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    child: Text(
                      'SET',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Text(
                      unit.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'REPS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 50,
                    child: Text(
                      'DONE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            const SizedBox(height: 4),
            // Set rows
            ...workoutExercise.sets.map((s) {
              return SetRowWidget(
                set: s,
                unit: unit,
                onUpdate: (updatedSet) => onUpdateSet(s.id, updatedSet),
                onToggleComplete: () => onToggleSet(s.id),
                onDelete: () => onRemoveSet(s.id),
              );
            }),
            const SizedBox(height: 10),
            // Large Add Set button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: onAddSet,
                icon: const Icon(
                  Icons.add_rounded,
                  size: 20,
                  color: AppTheme.accentGold,
                ),
                label: const Text('Add Set'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
