import 'package:flutter/material.dart';
import 'package:ironlog/models/workout.dart';
import 'package:ironlog/screens/active_workout_screen.dart';
import 'package:ironlog/screens/workout_detail_screen.dart';
import 'package:ironlog/services/active_workout_service.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/date_utils.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/empty_state_widget.dart';
import 'package:ironlog/widgets/workout_card.dart';

class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  final DatabaseService _db = DatabaseService();
  final SettingsService _settingsService = SettingsService();
  final ActiveWorkoutService _activeWorkoutService = ActiveWorkoutService();

  List<Workout> _workouts = [];
  Set<String> _prWorkoutIds = {};
  String _selectedWeekFilter = 'All';
  bool _isLoading = true;

  static const List<String> _weekFilters = [
    'All',
    'This Week',
    'Last Week',
    'Earlier',
  ];

  @override
  void initState() {
    super.initState();
    _loadWorkouts();
  }

  Future<void> _loadWorkouts() async {
    setState(() => _isLoading = true);
    final list = await _db.getWorkouts();
    final prs = await _db.getAllPersonalRecords();
    final prIds = prs.map((p) => p.workoutId).toSet();

    if (!mounted) return;
    setState(() {
      _workouts = list;
      _prWorkoutIds = prIds;
      _isLoading = false;
    });
  }

  List<Workout> get _filteredWorkouts {
    if (_selectedWeekFilter == 'All') return _workouts;
    final now = DateTime.now();
    final thisWeekStart = AppDateUtils.startOfWeek(now);
    final thisWeekEnd = AppDateUtils.endOfWeek(now);
    final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));

    return _workouts.where((w) {
      if (_selectedWeekFilter == 'This Week') {
        return !w.startTime.isBefore(thisWeekStart) &&
            !w.startTime.isAfter(thisWeekEnd);
      } else if (_selectedWeekFilter == 'Last Week') {
        return !w.startTime.isBefore(lastWeekStart) &&
            w.startTime.isBefore(thisWeekStart);
      } else {
        return w.startTime.isBefore(lastWeekStart);
      }
    }).toList();
  }

  void _startWorkout() {
    _activeWorkoutService.startWorkout();
    Navigator.of(context)
        .push(
          MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
        )
        .then((_) => _loadWorkouts());
  }

  @override
  Widget build(BuildContext context) {
    final unit = _settingsService.weightUnit;
    final filtered = _filteredWorkouts;
    final totalVol = filtered.fold<double>(0.0, (sum, w) => sum + w.totalVolumeKg);
    final secondary = AppTheme.secondaryTextColor(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _loadWorkouts,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _workouts.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.fitness_center_rounded,
                  title: 'No Workouts Logged',
                  subtitle:
                      'Your workout sessions will appear here with duration, volume, and sets history.',
                  buttonLabel: 'Start First Workout',
                  onButtonPressed: _startWorkout,
                )
              : RefreshIndicator(
                  onRefresh: _loadWorkouts,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Summary header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        child: Text(
                          '${filtered.length} ${filtered.length == 1 ? 'SESSION' : 'SESSIONS'} · ${UnitConverter.formatVolume(totalVol, unit).toUpperCase()}',
                          style: AppTheme.numeralStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.accentGold,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      // Horizontal week filter chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: _weekFilters.map((filter) {
                            final isSelected = filter == _selectedWeekFilter;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(
                                    () => _selectedWeekFilter = filter),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.accentGold
                                        : AppTheme.cardColor(context),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.accentGold
                                          : AppTheme.borderColor(context),
                                    ),
                                  ),
                                  child: Text(
                                    filter,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppTheme.onGold
                                          : secondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  'No sessions in $_selectedWeekFilter',
                                  style: TextStyle(color: secondary),
                                ),
                              )
                            : ListView.builder(
                                padding:
                                    const EdgeInsets.fromLTRB(0, 2, 0, 88),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final w = filtered[index];
                                  return WorkoutCard(
                                    workout: w,
                                    unit: unit,
                                    hasPr: _prWorkoutIds.contains(w.id),
                                    onTap: () {
                                      Navigator.of(context)
                                          .push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  WorkoutDetailScreen(
                                                workoutId: w.id,
                                              ),
                                            ),
                                          )
                                          .then((_) => _loadWorkouts());
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startWorkout,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Start Workout',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
