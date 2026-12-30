import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/core/errors/app_exception.dart';
import 'package:mychoice_app/features/decision_history/domain/entities/decision_history.dart';
import 'package:mychoice_app/features/decision_history/domain/repositories/decision_history_repository.dart';
import 'package:mychoice_app/features/decision_history/presentation/providers/decision_history_provider.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_controller.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_status_repository.dart';
import 'package:mychoice_app/screens/user/decision/create_decision_screen.dart';
import 'package:mychoice_app/screens/user/decision/result_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  testWidgets('shows the Premium prompt when a Basic daily limit is reached', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            DecisionHistoryProvider(repository: _DailyLimitRepository()),
        child: MaterialApp(
          home: const ResultScreen(),
          routes: {
            '/profile/premium-plan': (_) =>
                const Scaffold(body: Text('Premium plan')),
          },
        ),
      ),
    );
    await tester.pump();

    final saveButton = find.text('Save Decision');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Daily Basic decision limit reached'), findsOneWidget);
    expect(
      find.textContaining('one successfully saved decision'),
      findsOneWidget,
    );

    await tester.tap(find.text('View Premium'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Premium plan'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('lets a Basic user return to the dashboard from the prompt', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            DecisionHistoryProvider(repository: _DailyLimitRepository()),
        child: MaterialApp(
          home: const ResultScreen(),
          routes: {
            '/dashboard': (_) => const Scaffold(body: Text('Dashboard')),
          },
        ),
      ),
    );
    await tester.pump();

    final saveButton = find.text('Save Decision');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Back to Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
    'shows the limit prompt before a Basic user calculates a decision',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) =>
              DecisionHistoryProvider(repository: _DailyLimitRepository()),
          child: MaterialApp(
            home: const CreateDecisionScreen(
              initialCategory: 'Technology',
              initialSubcategory: 'Laptop',
              initialOptions: ['Option 1', 'Option 2'],
            ),
            routes: {
              '/profile/premium-plan': (_) =>
                  const Scaffold(body: Text('Premium plan')),
              '/dashboard': (_) => const Scaffold(body: Text('Dashboard')),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final button = find.text('Make a Decision');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('Daily Basic decision limit reached'), findsOneWidget);
      expect(find.text('Almost done! 🎉'), findsNothing);
      await tester.binding.setSurfaceSize(null);
    },
  );
  testWidgets('a tour demo result is never saved and skips the daily limit', (
    tester,
  ) async {
    final repository = _DailyLimitRepository();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => DecisionHistoryProvider(repository: repository),
        child: const MaterialApp(home: ResultScreen(isTourDemo: true)),
      ),
    );
    await tester.pump();

    final saveButton = find.text('Save Decision');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.textContaining('demo decision from the guide tour'),
      findsOneWidget,
    );
    expect(find.text('Daily Basic decision limit reached'), findsNothing);
    expect(repository.canCreateCalls, 0);
    expect(repository.createCalls, 0);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('a decision during the active tour skips the daily limit', (
    tester,
  ) async {
    final repository = _DailyLimitRepository();
    final tour = GuidedTourController(
      statusRepository: _TourNotCompletedRepository(),
    );
    await tour.maybeStart('demo-user');
    expect(tour.isActive, isTrue);

    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: tour),
          ChangeNotifierProvider(
            create: (_) => DecisionHistoryProvider(repository: repository),
          ),
        ],
        child: const MaterialApp(
          home: CreateDecisionScreen(
            initialCategory: 'Technology',
            initialSubcategory: 'Laptop',
            initialOptions: ['Option 1', 'Option 2'],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final button = find.text('Make a Decision');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Daily Basic decision limit reached'), findsNothing);
    expect(find.text('Almost done! 🎉'), findsOneWidget);
    expect(repository.canCreateCalls, 0);
    await tester.binding.setSurfaceSize(null);
    tour.dispose();
  });
}

class _TourNotCompletedRepository implements GuidedTourStatusRepository {
  @override
  Future<bool> isCompleted() async => false;

  @override
  Future<void> markCompleted() async {}
}

class _DailyLimitRepository implements DecisionHistoryRepository {
  int canCreateCalls = 0;
  int createCalls = 0;

  @override
  Future<bool> canCreateDecisionToday() async {
    canCreateCalls++;
    return false;
  }

  @override
  Future<DecisionHistory> createDecisionHistory({
    required String category,
    String? subcategory,
    required String title,
    required double score,
    String? finalOption,
    DateTime? decisionDate,
    Map<String, dynamic>? priorities,
    Map<String, dynamic>? resultPayload,
  }) async {
    createCalls++;
    throw PlanLimitExceededException(
      message: 'Daily decision limit reached.',
      feature: 'daily_decisions',
      limit: 1,
      attempted: 2,
      code: 'BASIC_DAILY_DECISION_LIMIT',
    );
  }

  @override
  Future<void> deleteDecisionHistory(String id) async {}

  @override
  Future<DecisionHistory?> getDecisionHistoryById(String id) async => null;

  @override
  Future<List<DecisionHistory>> getDecisionHistories() async => [];

  @override
  Future<void> updateReviewAndRating({
    required String decisionHistoryId,
    required int rating,
    String? review,
  }) async {}
}
