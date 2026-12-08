import 'package:flutter/material.dart';
import 'package:ironlog/models/exercise.dart';
import 'package:ironlog/models/exercise_progress_point.dart';
import 'package:ironlog/models/personal_record.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/confirm_dialog.dart';
import 'package:ironlog/widgets/custom_line_chart.dart';
import 'package:ironlog/widgets/pr_badge.dart';

class ExerciseDetailScreen extends StatefulWidget {
  final Exercise exercise;

  const ExerciseDetailScreen({super.key, required this.exercise});

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  final DatabaseService _db = DatabaseService();
  final SettingsService _settingsService = SettingsService();

  List<PersonalRecord> _prs = [];
  List<ExerciseProgressPoint> _progressPoints = [];
  String _selectedRange = 'ALL';
  bool _isLoading = true;

  static const List<String> _ranges = ['1M', '3M', '6M', 'ALL'];

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);
    final prs = await _db.getPersonalRecordsByExercise(widget.exercise.id);
    final points = await _db.getExerciseProgress(widget.exercise.id);

    if (!mounted) return;
    setState(() {
      _prs = prs;
      _progressPoints = points;
      _isLoading = false;
    });
  }

  List<ExerciseProgressPoint> get _filteredPoints {
    if (_selectedRange == 'ALL' || _progressPoints.isEmpty) {
      return _progressPoints;
    }
    final now = DateTime.now();
    final days = switch (_selectedRange) {
      '1M' => 30,
      '3M' => 90,
      '6M' => 180,
      _ => 36500,
    };
    final cutoff = now.subtract(Duration(days: days));
    return _progressPoints.where((p) => !p.date.isBefore(cutoff)).toList();
  }

  Future<void> _deleteExercise() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => const ConfirmDialog(
        title: 'Delete Exercise',
        content:
            'Delete this custom exercise? Past workouts referencing it will remain.',
        confirmLabel: 'Delete',
        isDestructive: true,
      ),
    );

    if (confirm == true && mounted) {
      await _db.deleteExercise(widget.exercise.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = _settingsService.weightUnit;
    final ex = widget.exercise;
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final border = AppTheme.borderColor(context);

    PersonalRecord? best1Rm;
    PersonalRecord? bestWeight;
    for (final pr in _prs) {
      if (pr.recordType == 'oneRepMax') {
        if (best1Rm == null || pr.value > best1Rm.value) best1Rm = pr;
      } else {
        if (bestWeight == null || pr.value > bestWeight.value) bestWeight = pr;
      }
    }
    final heroPr = bestWeight ?? best1Rm;

    return Scaffold(
      appBar: AppBar(
        title: Text(ex.name),
        actions: [
          if (ex.isCustom)
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppTheme.accentRed,
              ),
              tooltip: 'Delete custom exercise',
              onPressed: _deleteExercise,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header badges + bold title
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.accentGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.accentGold.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          ex.muscleGroup,
                          style: const TextStyle(
                            color: AppTheme.accentGold,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (ex.isCustom)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: elevated,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: border),
                          ),
                          child: Text(
                            'Custom',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: secondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ex.name,
                    style: AppTheme.headlineStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (ex.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      ex.notes,
                      style: TextStyle(
                        fontSize: 13,
                        color: secondary,
                        height: 1.4,
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Best Set / PR Card
                  if (heroPr != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'BEST SET',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: secondary,
                                  ),
                                ),
                                const PrBadge(
                                  label: 'PR',
                                  isGold: false,
                                  fontSize: 11,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${UnitConverter.formatWeight(heroPr.value, unit)} × ${heroPr.reps}',
                                    style: AppTheme.numeralStyle(
                                      fontSize: 40,
                                      fontWeight: FontWeight.w800,
                                      height: 1.05,
                                    ),
                                  ),
                                ),
                                if (best1Rm != null)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Est. 1RM',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: secondary,
                                        ),
                                      ),
                                      Text(
                                        UnitConverter.formatWeight(
                                            best1Rm.value, unit),
                                        style: AppTheme.numeralStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.accentGold,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Divider(color: border.withValues(alpha: 0.5)),
                            const SizedBox(height: 8),
                            Text(
                              'Achieved ${UnitConverter.formatDate(heroPr.achievedAt)}',
                              style: TextStyle(fontSize: 12, color: secondary),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 14),

                  // Progress Chart Card with timeframe filter pills
                  Card(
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
                                    Text(
                                      'Strength Progress',
                                      style: AppTheme.headlineStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      'Estimated 1RM over time',
                                      style: TextStyle(
                                          fontSize: 12, color: secondary),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: elevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: _ranges.map((range) {
                                    final isSelected = range == _selectedRange;
                                    return GestureDetector(
                                      onTap: () => setState(
                                          () => _selectedRange = range),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppTheme.accentGold
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(7),
                                        ),
                                        child: Text(
                                          range,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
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
                          const SizedBox(height: 16),
                          CustomLineChart(
                            points: _filteredPoints,
                            unit: unit,
                            height: 170,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Personal Records
                  Text(
                    'Personal Records',
                    style: AppTheme.headlineStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (_prs.isEmpty)
                    Text(
                      'No PRs yet for this exercise.',
                      style: TextStyle(color: secondary),
                    )
                  else
                    ..._prs.map((pr) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const PrBadge(
                            label: 'PR',
                            isGold: false,
                            fontSize: 11,
                          ),
                          title: Text(
                            pr.recordTypeLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'Achieved on ${UnitConverter.formatDate(pr.achievedAt)}',
                            style: TextStyle(fontSize: 12, color: secondary),
                          ),
                          trailing: Text(
                            UnitConverter.formatWeight(pr.value, unit),
                            style: AppTheme.numeralStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accentGold,
                            ),
                          ),
                        ),
                      );
                    }),

                  if (_progressPoints.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'History',
                          style: AppTheme.headlineStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${_progressPoints.length} sessions',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._progressPoints.reversed.take(10).map((pt) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      UnitConverter.formatDate(pt.date),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: secondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${UnitConverter.formatWeight(pt.weightKg, unit)} × ${pt.reps} reps',
                                      style: AppTheme.numeralStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Est. 1RM',
                                    style: TextStyle(
                                        fontSize: 11, color: secondary),
                                  ),
                                  Text(
                                    UnitConverter.formatWeight(
                                        pt.estimated1Rm, unit),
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
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
    );
  }
}
