import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironlog/models/exercise.dart';
import 'package:ironlog/models/personal_record.dart';
import 'package:ironlog/models/workout.dart';
import 'package:ironlog/models/workout_exercise.dart';
import 'package:ironlog/models/workout_set.dart';
import 'package:ironlog/screens/main_scaffold.dart';
import 'package:ironlog/screens/dashboard_screen.dart';
import 'package:ironlog/screens/workouts_screen.dart';
import 'package:ironlog/screens/workout_detail_screen.dart';
import 'package:ironlog/screens/active_workout_screen.dart';
import 'package:ironlog/screens/exercises_screen.dart';
import 'package:ironlog/screens/exercise_detail_screen.dart';
import 'package:ironlog/screens/stats_screen.dart';
import 'package:ironlog/screens/settings_screen.dart';
import 'package:ironlog/screens/select_exercise_modal.dart';
import 'package:ironlog/screens/add_custom_exercise_dialog.dart';
import 'package:ironlog/services/active_workout_service.dart';
import 'package:ironlog/services/database_service.dart';
import 'package:ironlog/services/settings_service.dart';
import 'package:ironlog/utils/app_theme.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.darkTheme,
      home: child,
    );

void main() {
  setUp(() async {
    DatabaseService().enableInMemoryMode();
    await DatabaseService().clearAllData();
  });

  group('MainScaffold navigation', () {
    testWidgets('renders NavigationBar destinations and switches tabs', (tester) async {
      await tester.pumpWidget(_wrap(const MainScaffold()));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Workouts'), findsOneWidget);
      expect(find.text('Exercises'), findsOneWidget);
      expect(find.text('Stats'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      // Tap Workouts tab
      await tester.tap(find.text('Workouts'));
      await tester.pumpAndSettle();
      expect(find.text('Workout History'), findsOneWidget);

      // Tap Exercises tab
      await tester.tap(find.text('Exercises'));
      await tester.pumpAndSettle();
      expect(find.text('Exercises & PRs'), findsOneWidget);

      // Tap Stats tab
      await tester.tap(find.text('Stats'));
      await tester.pumpAndSettle();
      expect(find.text('Analytics & Stats'), findsOneWidget);

      // Tap Settings tab
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Units & Measurements'), findsOneWidget);
    });
  });

  group('DashboardScreen widget', () {
    testWidgets('renders start workout button and metric cards', (tester) async {
      await tester.pumpWidget(_wrap(DashboardScreen(onNavigateToTab: (_) {})));
      await tester.pumpAndSettle();

      expect(find.text('IronLog'), findsOneWidget);
      expect(find.text('START WORKOUT'), findsOneWidget);
      expect(find.text('This Week Vol'), findsOneWidget);
      expect(find.text('Consistency'), findsOneWidget);
    });

    testWidgets('renders populated weekly volume, last workout, and latest PRs', (tester) async {
      final db = DatabaseService();
      final now = DateTime.now();
      await db.insertWorkout(
        Workout(
          id: 'w_dash_1',
          name: 'Morning Heavy Push',
          startTime: now,
          endTime: now.add(const Duration(minutes: 50)),
          durationSeconds: 3000,
          totalVolumeKg: 5400,
          totalSets: 10,
        ),
      );
      await db.savePersonalRecord(
        PersonalRecord(
          id: 'pr_dash_1',
          exerciseId: 'builtin_bench_press',
          exerciseName: 'Bench Press',
          recordType: 'maxWeight',
          value: 100,
          weightKg: 100,
          reps: 5,
          achievedAt: now,
          workoutId: 'w_dash_1',
        ),
      );

      await tester.pumpWidget(_wrap(DashboardScreen(onNavigateToTab: (_) {})));
      await tester.pumpAndSettle();

      expect(find.text('5,400'), findsOneWidget);
      expect(find.text('kg lifted'), findsOneWidget);
      expect(find.text('Morning Heavy Push'), findsOneWidget);
      expect(find.text('Latest PRs'), findsOneWidget);
      expect(find.text('NEW PR'), findsOneWidget);
      expect(find.text('Recovery & Suggestion'), findsOneWidget);
    });
  });

  group('WorkoutsScreen widget', () {
    testWidgets('renders empty state when no history exists', (tester) async {
      await tester.pumpWidget(_wrap(const WorkoutsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('No Workouts Logged'), findsOneWidget);
      expect(find.text('Start First Workout'), findsOneWidget);
    });
  });

  group('ExercisesScreen widget', () {
    testWidgets('renders Library and PRs tabs and lists built-in exercises', (tester) async {
      await tester.pumpWidget(_wrap(const ExercisesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Personal Records'), findsOneWidget);
      expect(find.text('12 MOVEMENTS'), findsOneWidget);
      expect(find.text('Barbell Row'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);
      expect(find.text('Bicep Curl'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Squat');
      await tester.pumpAndSettle();
      expect(find.text('1 MOVEMENT'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ListView),
          matching: find.text('Squat'),
        ),
        findsOneWidget,
      );
      expect(find.text('Bench Press'), findsNothing);
    });
  });

  group('AddCustomExerciseDialog form', () {
    testWidgets('validates required name field before save', (tester) async {
      await tester.pumpWidget(_wrap(const AddCustomExerciseDialog()));
      await tester.pumpAndSettle();

      expect(find.text('Add Custom Exercise'), findsOneWidget);
      expect(find.text('Save Exercise'), findsOneWidget);

      await tester.tap(find.text('Save Exercise'));
      await tester.pumpAndSettle();

      expect(find.text('Exercise name is required'), findsOneWidget);
    });
  });

  group('StatsScreen widget', () {
    testWidgets('renders analytics headers and streak banner', (tester) async {
      await tester.pumpWidget(_wrap(const StatsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Analytics & Stats'), findsOneWidget);
      expect(find.text('WORKOUTS THIS WEEK'), findsOneWidget);
      expect(find.text('Weekly Volume History'), findsOneWidget);
      expect(find.text('Exercise Progression'), findsOneWidget);
      expect(find.text('4W'), findsOneWidget);
      expect(find.text('8W'), findsOneWidget);
      expect(find.text('12W'), findsOneWidget);

      await tester.tap(find.text('4W'));
      await tester.pumpAndSettle();
      expect(find.text('LAST 4 WEEKS'), findsOneWidget);
    });
  });

  group('SettingsScreen widget', () {
    testWidgets('renders unit switch, rest presets, and data options', (tester) async {
      await tester.pumpWidget(_wrap(const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Units & Measurements'), findsOneWidget);
      expect(find.text('Weight Unit'), findsOneWidget);
      expect(find.text('Rest Timer Defaults'), findsOneWidget);
      expect(find.text('Data Management'), findsOneWidget);
      expect(find.text('Export Backup (JSON)'), findsOneWidget);
      expect(find.text('Clear All Data'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Dark Mode'), findsOneWidget);
      expect(find.text('30s'), findsOneWidget);
      expect(find.text('60s'), findsOneWidget);
      expect(find.text('90s'), findsOneWidget);
      expect(find.text('120s'), findsOneWidget);
    });

    testWidgets('toggles Dark Mode appearance setting', (tester) async {
      await tester.pumpWidget(_wrap(const SettingsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      expect(SettingsService().themeMode, 'light');

      await tester.tap(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      expect(SettingsService().themeMode, 'dark');
    });
  });

  group('WorkoutsScreen with data', () {
    testWidgets('renders week filter chips and session summary when workouts exist', (tester) async {
      final db = DatabaseService();
      await db.insertWorkout(
        Workout(
          id: 'w_hist_1',
          name: 'Push Session',
          startTime: DateTime.now(),
          durationSeconds: 3600,
          totalVolumeKg: 4200,
          totalSets: 9,
          exercises: const [
            WorkoutExercise(
              id: 'we_hist_1',
              workoutId: 'w_hist_1',
              exerciseId: 'builtin_bench_press',
              exerciseName: 'Bench Press',
              muscleGroup: 'Chest',
              orderIndex: 0,
              sets: [
                WorkoutSet(
                  id: 's_hist_1',
                  workoutExerciseId: 'we_hist_1',
                  setOrder: 1,
                  weightKg: 80,
                  reps: 5,
                  isCompleted: true,
                ),
              ],
            ),
          ],
        ),
      );

      await tester.pumpWidget(_wrap(const WorkoutsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('All'), findsOneWidget);
      expect(find.text('This Week'), findsOneWidget);
      expect(find.text('Last Week'), findsOneWidget);
      expect(find.text('Earlier'), findsOneWidget);
      expect(find.text('Push Session'), findsOneWidget);

      await tester.tap(find.text('Last Week'));
      await tester.pumpAndSettle();
      expect(find.text('Push Session'), findsNothing);
      expect(find.text('No sessions in Last Week'), findsOneWidget);

      await tester.tap(find.text('This Week'));
      await tester.pumpAndSettle();
      expect(find.text('Push Session'), findsOneWidget);
    });
  });

  group('ActiveWorkoutScreen widget', () {
    testWidgets('renders prominent rest timer chip, exercise sets, and finish CTA', (tester) async {
      final service = ActiveWorkoutService();
      service.cancelWorkout();
      service.startWorkout(name: 'Heavy Push');
      service.addExercise(Exercise(
        id: 'builtin_bench_press',
        name: 'Bench Press',
        muscleGroup: 'Chest',
        createdAt: DateTime(2026, 12, 8),
      ));

      await tester.pumpWidget(_wrap(const ActiveWorkoutScreen()));
      await tester.pump();

      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);
      expect(find.text('Add Set'), findsOneWidget);
      expect(find.text('Add Exercise'), findsOneWidget);
      expect(find.text('FINISH WORKOUT'), findsOneWidget);

      service.cancelWorkout();
    });
  });

  group('WorkoutDetailScreen widget', () {
    testWidgets('renders completed workout metrics and exercise breakdown', (tester) async {
      final db = DatabaseService();
      await db.insertWorkout(
        Workout(
          id: 'w_det_1',
          name: 'Leg Day',
          startTime: DateTime(2026, 12, 8, 10, 0),
          durationSeconds: 3000,
          totalVolumeKg: 3600,
          totalSets: 3,
          exercises: const [
            WorkoutExercise(
              id: 'we_det_1',
              workoutId: 'w_det_1',
              exerciseId: 'builtin_squat',
              exerciseName: 'Squat',
              muscleGroup: 'Legs',
              orderIndex: 0,
              sets: [
                WorkoutSet(
                  id: 's_det_1',
                  workoutExerciseId: 'we_det_1',
                  setOrder: 1,
                  weightKg: 120,
                  reps: 3,
                  isCompleted: true,
                ),
              ],
            ),
          ],
        ),
      );

      await tester.pumpWidget(_wrap(const WorkoutDetailScreen(workoutId: 'w_det_1')));
      await tester.pumpAndSettle();

      expect(find.text('Workout Completed'), findsOneWidget);
      expect(find.text('Exercise Breakdown'), findsOneWidget);
      expect(find.text('Squat'), findsOneWidget);
      expect(find.text('3 × 120 kg'), findsOneWidget);
    });
  });

  group('ExerciseDetailScreen widget', () {
    testWidgets('renders muscle group, timeframe pills, and Personal Records section', (tester) async {
      final ex = Exercise(
        id: 'builtin_bench_press',
        name: 'Bench Press',
        muscleGroup: 'Chest',
        notes: 'Compound barbell chest movement.',
        createdAt: DateTime(2026, 12, 8),
      );

      await tester.pumpWidget(_wrap(ExerciseDetailScreen(exercise: ex)));
      await tester.pumpAndSettle();

      expect(find.text('Chest'), findsOneWidget);
      expect(find.text('Strength Progress'), findsOneWidget);
      expect(find.text('1M'), findsOneWidget);
      expect(find.text('3M'), findsOneWidget);
      expect(find.text('6M'), findsOneWidget);
      expect(find.text('ALL'), findsOneWidget);
      expect(find.text('Personal Records'), findsOneWidget);
    });
  });

  group('SelectExerciseModal widget', () {
    testWidgets('renders search field, muscle-group chips, and exercise rows', (tester) async {
      await tester.pumpWidget(_wrap(
        Scaffold(
          body: SelectExerciseModal(
            onExerciseSelected: (_) {},
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Add Exercise'), findsOneWidget);
      expect(find.text('Search exercises...'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);
    });
  });
}
