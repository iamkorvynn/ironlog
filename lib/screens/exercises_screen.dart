import 'package:flutter/material.dart';
import 'package:ironlog/models/exercise.dart';
import 'package:ironlog/models/personal_record.dart';
import 'package:ironlog/screens/add_custom_exercise_dialog.dart';
import 'package:ironlog/screens/exercise_detail_screen.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/filter_utils.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/exercise_card.dart';
import 'package:ironlog/widgets/muscle_group_selector.dart';
import 'package:ironlog/widgets/pr_badge.dart';

class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key});

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen>
    with SingleTickerProviderStateMixin {
  final DatabaseService _db = DatabaseService();
  final SettingsService _settingsService = SettingsService();

  late TabController _tabController;
  List<Exercise> _exercises = [];
  Map<String, PersonalRecord> _exercise1RmMap = {};
  List<PersonalRecord> _allPrs = [];
  String _selectedGroup = 'All';
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final exList = await _db.getExercises();
    final prList = await _db.getAllPersonalRecords();

    final Map<String, PersonalRecord> prMap = {};
    for (final pr in prList) {
      if (pr.recordType == 'oneRepMax') {
        if (!prMap.containsKey(pr.exerciseId) ||
            pr.value > prMap[pr.exerciseId]!.value) {
          prMap[pr.exerciseId] = pr;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _exercises = exList;
      _exercise1RmMap = prMap;
      _allPrs = prList;
      _isLoading = false;
    });
  }

  void _openAddDialog() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const AddCustomExerciseDialog(),
    );
    if (created == true) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = _settingsService.weightUnit;
    final secondary = AppTheme.secondaryTextColor(context);
    final elevated = AppTheme.elevatedSurfaceColor(context);
    final border = AppTheme.borderColor(context);

    final filteredExercises = FilterUtils.filterExercises(
      exercises: _exercises,
      selectedMuscleGroup: _selectedGroup,
      searchQuery: _searchQuery,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercises & PRs'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Library'),
            Tab(text: 'Personal Records'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Library Tab
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Exercise Library',
                      style: AppTheme.headlineStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: elevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        '${filteredExercises.length} ${filteredExercises.length == 1 ? 'MOVEMENT' : 'MOVEMENTS'}',
                        style: AppTheme.numeralStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: secondary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
              MuscleGroupSelector(
                selected: _selectedGroup,
                onSelected: (grp) => setState(() => _selectedGroup = grp),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredExercises.isEmpty
                        ? Center(
                            child: Text(
                              'No exercises match "$_searchQuery"',
                              style: TextStyle(color: secondary),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 84),
                            itemCount: filteredExercises.length,
                            itemBuilder: (context, i) {
                              final ex = filteredExercises[i];
                              return ExerciseCard(
                                exercise: ex,
                                best1RmPr: _exercise1RmMap[ex.id],
                                unit: unit,
                                onTap: () {
                                  Navigator.of(context)
                                      .push(
                                        MaterialPageRoute(
                                          builder: (_) => ExerciseDetailScreen(
                                            exercise: ex,
                                          ),
                                        ),
                                      )
                                      .then((_) => _loadData());
                                },
                              );
                            },
                          ),
              ),
            ],
          ),

          // 2. Personal Records Tab
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _allPrs.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          'No personal records yet.\nLog completed workouts to earn PR badges!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: secondary, height: 1.5),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(0, 12, 0, 84),
                      itemCount: _allPrs.length,
                      itemBuilder: (context, i) {
                        final pr = _allPrs[i];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 5),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentGold
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.emoji_events_rounded,
                                    color: AppTheme.accentGold,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pr.exerciseName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          PrBadge(
                                            label: pr.recordTypeLabel,
                                            isGold: false,
                                            fontSize: 10,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${pr.reps} reps',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  UnitConverter.formatWeight(pr.value, unit),
                                  style: AppTheme.numeralStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.accentGold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddDialog,
        tooltip: 'Add Custom Exercise',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
