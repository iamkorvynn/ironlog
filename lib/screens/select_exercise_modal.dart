import 'package:flutter/material.dart';
import 'package:ironlog/models/exercise.dart';
import 'package:ironlog/models/personal_record.dart';
import 'package:ironlog/screens/add_custom_exercise_dialog.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/filter_utils.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/muscle_group_selector.dart';
import 'package:ironlog/widgets/pr_badge.dart';

class SelectExerciseModal extends StatefulWidget {
  final ValueChanged<Exercise> onExerciseSelected;

  const SelectExerciseModal({super.key, required this.onExerciseSelected});

  @override
  State<SelectExerciseModal> createState() => _SelectExerciseModalState();
}

class _SelectExerciseModalState extends State<SelectExerciseModal> {
  final DatabaseService _db = DatabaseService();
  final SettingsService _settingsService = SettingsService();

  List<Exercise> _allExercises = [];
  Map<String, PersonalRecord> _bestPrMap = {};
  String _selectedGroup = 'All';
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExercises();
  }

  Future<void> _loadExercises() async {
    setState(() => _isLoading = true);
    final list = await _db.getExercises();
    final prs = await _db.getAllPersonalRecords();

    final Map<String, PersonalRecord> prMap = {};
    for (final pr in prs) {
      if (!prMap.containsKey(pr.exerciseId) ||
          pr.value > prMap[pr.exerciseId]!.value) {
        prMap[pr.exerciseId] = pr;
      }
    }

    if (!mounted) return;
    setState(() {
      _allExercises = list;
      _bestPrMap = prMap;
      _isLoading = false;
    });
  }

  void _openAddCustomDialog() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const AddCustomExerciseDialog(),
    );
    if (created == true) {
      _loadExercises();
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = _settingsService.weightUnit;
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final border = AppTheme.borderColor(context);

    final filtered = FilterUtils.filterExercises(
      exercises: _allExercises,
      selectedMuscleGroup: _selectedGroup,
      searchQuery: _searchQuery,
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Drag handle
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Add Exercise',
                      style: AppTheme.headlineStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openAddCustomDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Custom'),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: elevated,
                      ),
                      icon: Icon(Icons.close_rounded, color: secondary),
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
            // Search input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search exercises...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ),
            const SizedBox(height: 12),
            // Muscle group chips
            MuscleGroupSelector(
              selected: _selectedGroup,
              onSelected: (group) => setState(() => _selectedGroup = group),
            ),
            const SizedBox(height: 10),
            // Exercise list
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? Center(
                          child: Text(
                            'No matching exercises',
                            style: TextStyle(color: secondary),
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filtered.length,
                          itemBuilder: (context, i) {
                            final ex = filtered[i];
                            final bestPr = _bestPrMap[ex.id];

                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: elevated,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: border),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  widget.onExerciseSelected(ex);
                                  Navigator.of(context).pop();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              ex.name,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              ex.muscleGroup,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: secondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (bestPr != null) ...[
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const PrBadge(
                                                  label: 'PR',
                                                  isGold: false,
                                                  fontSize: 10,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  '${UnitConverter.formatWeight(bestPr.value, unit)} × ${bestPr.reps}',
                                                  style: AppTheme.numeralStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              'Best set',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: secondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 10),
                                      ],
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          color: AppTheme.cardColor(context),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(color: border),
                                        ),
                                        child: const Icon(
                                          Icons.add_rounded,
                                          color: AppTheme.accentGold,
                                          size: 24,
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
          ],
        );
      },
    );
  }
}
