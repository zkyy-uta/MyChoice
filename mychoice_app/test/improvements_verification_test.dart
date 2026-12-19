import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/data/repositories/decision_engine_repository_impl.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_history/domain/entities/decision_history.dart';
import 'package:mychoice_app/features/decision_history/domain/repositories/decision_history_repository.dart';
import 'package:mychoice_app/features/decision_history/domain/services/saved_decision_codec.dart';
import 'package:mychoice_app/features/dashboard/domain/entities/decision_draft.dart';
import 'package:mychoice_app/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:mychoice_app/features/decision_history/presentation/providers/decision_history_provider.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_controller.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_overlay.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_status_repository.dart';
import 'package:mychoice_app/features/priority_setting/domain/usecases/auto_balance_usecase.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/entities/what_if_quota.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/entities/what_if_simulation_result.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/entities/what_if_usage_summary.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/repositories/what_if_usage_repository.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/usecases/recalculate_simulation_usecase.dart';
import 'package:mychoice_app/features/what_if_simulation/presentation/providers/simulation_provider.dart';
import 'package:mychoice_app/screens/user/decision/create_decision_screen.dart';
import 'package:mychoice_app/screens/user/decision/what_if_screen.dart';
import 'package:mychoice_app/screens/user/history/history_detail_screen.dart';
import 'package:mychoice_app/screens/user/insight/insight_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support/fake_decision_history_repository.dart';

class _FakeGuidedTourStatusRepository implements GuidedTourStatusRepository {
  bool completed = false;
  int markCompletedCalls = 0;

  @override
  Future<bool> isCompleted() async => completed;

  @override
  Future<void> markCompleted() async {
    completed = true;
    markCompletedCalls++;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('guided tour opens once per account, navigates, and skips', (
    tester,
  ) async {
    final status = _FakeGuidedTourStatusRepository();
    final controller = GuidedTourController(statusRepository: status);
    await controller.maybeStart('user-tour');
    expect(controller.isActive, isTrue);
    expect(controller.currentIndex, 0);

    await tester.pumpWidget(
      ChangeNotifierProvider<GuidedTourController>.value(
        value: controller,
        child: MaterialApp(
          home: const Scaffold(body: Text('Home')),
          builder: (context, child) => GuidedTourHost(child: child!),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Welcome to MyChoice'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tour-next')));
    await tester.pump();
    expect(find.text('Create a new decision'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tour-previous')));
    await tester.pump();
    expect(find.text('Welcome to MyChoice'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tour-skip')));
    await tester.pumpAndSettle();
    expect(controller.isActive, isFalse);
    expect(find.text('Welcome to MyChoice'), findsNothing);

    // Completion is saved in the database for this account.
    expect(status.completed, isTrue);
    expect(status.markCompletedCalls, 1);

    // Even with empty local storage (new device/browser), the tour stays
    // closed because completion lives on the account.
    SharedPreferences.setMockInitialValues({});
    final again = GuidedTourController(statusRepository: status);
    await again.maybeStart('user-tour');
    expect(again.isActive, isFalse);
    controller.dispose();
    again.dispose();
  });

  testWidgets('legacy local completion is copied to the account once', (
    tester,
  ) async {
    final status = _FakeGuidedTourStatusRepository();
    SharedPreferences.setMockInitialValues({
      'guided_tour_completed_legacy-user': true,
    });
    final controller = GuidedTourController(statusRepository: status);
    await controller.maybeStart('legacy-user');
    expect(controller.isActive, isFalse);
    expect(status.completed, isTrue);
    controller.dispose();
  });

  testWidgets('guided tour advances when the highlighted action is done', (
    tester,
  ) async {
    final controller = GuidedTourController();
    await controller.maybeStart('user-action');
    controller.next(); // step 1: dashboard create button
    expect(controller.currentIndex, 1);
    controller.onAction('open-create');
    expect(controller.currentIndex, 2);

    // Category, subcategory, options, criteria, priorities, and make decision
    // each wait until the real action is done.
    controller.next();
    expect(controller.currentIndex, 2);
    controller.onAction('category-selected');
    expect(controller.currentIndex, 3);
    controller.onAction('subcategory-selected');
    expect(controller.currentIndex, 4);
    controller.onAction('options-added');
    expect(controller.currentIndex, 5);
    controller.onAction('criteria-selected');
    expect(controller.currentIndex, 6);
    controller.onAction('priorities-set');
    expect(controller.currentIndex, 7);
    controller.next();
    expect(controller.currentIndex, 7);
    controller.onAction('result-opened');
    expect(controller.currentIndex, 8);
    controller.next();
    expect(controller.currentIndex, 9);
    await controller.finish();
    controller.dispose();
  });

  testWidgets('What-If accepts numeric weight input and updates the result', (
    tester,
  ) async {
    final setup = await _setUpSimulation();
    final provider = setup.provider;
    await tester.pumpWidget(
      ChangeNotifierProvider<SimulationProvider>.value(
        value: provider,
        child: const MaterialApp(home: WhatIfScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('what-if-input-price')),
      '20',
    );
    await tester.enterText(
      find.byKey(const Key('what-if-input-quality')),
      '80',
    );
    await tester.pump();

    expect(provider.simulatedWeights['price'], 20);
    expect(provider.simulatedWeights['quality'], 80);
    expect(provider.totalSimulatedWeight, 100);

    await tester.ensureVisible(find.text('Run Simulation'));
    await tester.tap(find.text('Run Simulation'));
    await tester.pump();
    expect(find.text('Processing Simulation'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Simulation Result'), findsOneWidget);
    expect(find.text('Option B'), findsWidgets);

    provider.dispose();
  });

  testWidgets('Insight shows real What-If usage data', (tester) async {
    final usage = _FakeWhatIfUsageRepository(
      const WhatIfUsageSummary(
        totalRuns: 2,
        decisionCount: 1,
        latestAt: null,
      ),
    );
    await tester.binding.setSurfaceSize(const Size(390, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => DecisionHistoryProvider(
              repository: FakeDecisionHistoryRepository(),
            ),
          ),
          Provider<WhatIfUsageRepository>.value(value: usage),
        ],
        child: const MaterialApp(home: InsightScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 What-If simulations used'), findsOneWidget);
    expect(find.text('Across 1 decision.'), findsOneWidget);
    expect(find.text('No What-If usage yet'), findsNothing);
  });

  test('saved decision codec restores the original result', () async {
    final data = await _savedDecisionData();
    final encoded = SavedDecisionCodec.encode(data);
    final decoded = SavedDecisionCodec.decode(encoded);

    expect(decoded, isNotNull);
    expect(decoded!.category, 'Education');
    expect(decoded.subcategory, 'Course');
    expect(decoded.result.ranking.first.alternative.name, 'Option B');
    expect(decoded.matrix.criteria.map((c) => c.name), contains('Quality'));
    expect(decoded.matrix.values['a']!['price'], 10);
    expect(decoded.weights['quality'], 80);
    expect(decoded.priorities['Quality'], 80);
  });

  testWidgets('History opens the original saved decision result', (
    tester,
  ) async {
    final data = await _savedDecisionData();
    final payload = SavedDecisionCodec.encode(data);
    final repository = _DetailRepository(payload);

    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => DecisionHistoryProvider(repository: repository),
        child: MaterialApp(
          home: HistoryDetailScreen(
            decisionHistoryId: 'hist-1',
            decision: HistoryDecision(
              id: 'hist-1',
              category: 'Education',
              title: 'Option B',
              score: 0.9,
              dateGroup: 'Today',
              date: 'Today',
              recordedAt: DateTime(2026, 12, 18),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('view-decision-result')));
    await tester.tap(find.byKey(const Key('view-decision-result')));
    await tester.pumpAndSettle();

    expect(find.text('Decision Results'), findsOneWidget);
    expect(find.text('Option B'), findsWidgets);
    expect(find.text('Decision Saved'), findsOneWidget);
    expect(repository.createCalls, 0);
  });

  testWidgets('saving a resumed draft keeps the same draft id and data', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final drafts = _RecordingDashboardRepository();

    await tester.pumpWidget(
      Provider<DashboardRepository>.value(
        value: drafts,
        child: const MaterialApp(
          home: CreateDecisionScreen(
            initialCategory: 'Technology',
            initialSubcategory: 'Laptop',
            initialDraftId: 'draft-42',
            initialTitle: 'Laptop choice',
            initialOptions: ['Option 1', 'Option 2'],
            initialCriteria: {'Price': true, 'Performance': true},
            initialPriorities: {'Price': 40, 'Performance': 60},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dynamic appState = tester.state(find.byType(WidgetsApp));
    await appState.didPopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave this page?'), findsOneWidget);

    await tester.tap(find.text('Save & leave'));
    await tester.pumpAndSettle();

    expect(drafts.savedDraftId, 'draft-42');
    expect(drafts.savedTitle, 'Laptop choice');
    expect(drafts.savedOptions, ['Option 1', 'Option 2']);
    expect(drafts.savedCriteria['Price'], isTrue);
    expect(drafts.savedCriteria['Performance'], isTrue);
    expect(drafts.savedPriorities['Price'], 40);
    expect(drafts.savedPriorities['Performance'], 60);
  });

  testWidgets('resuming a draft restores options, criteria, and weights', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: CreateDecisionScreen(
          initialCategory: 'Technology',
          initialSubcategory: 'Laptop',
          initialDraftId: 'draft-1',
          initialStepName: 'Step 5: Set Priorities',
          initialOptions: ['Option 1', 'Option 2'],
          initialCriteria: {
            'Price': true,
            'Performance': true,
            'Battery': false,
          },
          initialPriorities: {'Price': 30, 'Performance': 70},
          initialSpecs: {
            'Option 1': {
              'Price': 'Rp 10.000.000',
              'RAM': '16GB',
              'Storage': '512GB',
              'Battery': '60Wh',
              'Weight': '1.4 kg',
            },
            'Option 2': {
              'Price': 'Rp 12.000.000',
              'RAM': '8GB',
              'Storage': '256GB',
              'Battery': '50Wh',
              'Weight': '1.2 kg',
            },
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Options Compared (2)'), findsOneWidget);
    expect(find.text('Option 1'), findsWidgets);
    expect(find.text('Option 2'), findsWidgets);

    final priceField = tester.widget<TextField>(
      find.byKey(const Key('priority-input-Price')),
    );
    final performanceField = tester.widget<TextField>(
      find.byKey(const Key('priority-input-Performance')),
    );
    expect(priceField.controller?.text, '30');
    expect(performanceField.controller?.text, '70');

    final checkboxes = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    final priceCheckbox = checkboxes.firstWhere(
      (tile) => (tile.title as Text).data == 'Price',
    );
    final batteryCheckbox = checkboxes.firstWhere(
      (tile) => (tile.title as Text).data == 'Battery',
    );
    expect(priceCheckbox.value, isTrue);
    expect(batteryCheckbox.value, isFalse);
  });
}

Future<SavedDecisionData> _savedDecisionData() async {
  final price = Criterion(
    id: 'price',
    name: 'Price',
    type: CriterionType.cost,
    source: 'suggested',
  );
  final quality = Criterion(
    id: 'quality',
    name: 'Quality',
    type: CriterionType.benefit,
    source: 'suggested',
  );
  final alternatives = [
    const Alternative(id: 'a', name: 'Option A', source: 'custom'),
    const Alternative(id: 'b', name: 'Option B', source: 'custom'),
  ];
  final criteria = [price, quality];
  final criteriaMap = {
    for (final criterion in criteria) criterion.id: criterion,
  };
  final matrix = DecisionMatrix(
    alternatives: alternatives,
    criteria: criteria,
    values: {
      'a': {'price': 10, 'quality': 5},
      'b': {'price': 20, 'quality': 10},
    },
  );
  final weights = {'price': 20.0, 'quality': 80.0};
  final result = await DecisionEngineRepositoryImpl().calculate(
    matrix: matrix,
    weights: weights,
    criteriaMap: criteriaMap,
  );
  return SavedDecisionData(
    category: 'Education',
    subcategory: 'Course',
    priorities: const {'Price': 20.0, 'Quality': 80.0},
    result: result,
    matrix: matrix,
    criteriaMap: criteriaMap,
    weights: weights,
    excludedCriteria: const [],
    decisionKey: 'test-key',
  );
}

Future<_SimulationSetup> _setUpSimulation() async {
  final repository = DecisionEngineRepositoryImpl();
  final price = Criterion(
    id: 'price',
    name: 'Price',
    type: CriterionType.cost,
    source: 'suggested',
  );
  final quality = Criterion(
    id: 'quality',
    name: 'Quality',
    type: CriterionType.benefit,
    source: 'suggested',
  );
  final alternatives = [
    const Alternative(id: 'a', name: 'Option A', source: 'custom'),
    const Alternative(id: 'b', name: 'Option B', source: 'custom'),
  ];
  final criteria = [price, quality];
  final criteriaMap = {
    for (final criterion in criteria) criterion.id: criterion,
  };
  final matrix = DecisionMatrix(
    alternatives: alternatives,
    criteria: criteria,
    values: {
      'a': {'price': 10, 'quality': 5},
      'b': {'price': 20, 'quality': 10},
    },
  );
  final originalWeights = {'price': 50.0, 'quality': 50.0};
  final originalResult = await repository.calculate(
    matrix: matrix,
    weights: originalWeights,
    criteriaMap: criteriaMap,
  );
  final provider = SimulationProvider(
    recalculateUseCase: RecalculateSimulationUseCase(repository: repository),
    autoBalanceUseCase: AutoBalanceUseCase(),
  )..initialize(
    originalResult: originalResult,
    matrix: matrix,
    criteriaMap: criteriaMap,
    originalWeights: originalWeights,
    category: 'Education',
    subcategory: 'Course',
    decisionKey: 'sim-key',
  );
  return _SimulationSetup(provider);
}

class _SimulationSetup {
  const _SimulationSetup(this.provider);
  final SimulationProvider provider;
}

class _FakeWhatIfUsageRepository implements WhatIfUsageRepository {
  _FakeWhatIfUsageRepository(this.summary);

  final WhatIfUsageSummary summary;

  @override
  Future<WhatIfUsageSummary> getUsageSummary() async => summary;

  @override
  Future<WhatIfQuota> getQuota(String decisionKey) async =>
      const WhatIfQuota(allowed: true, used: 0, limit: 1, remaining: 1);

  @override
  Future<WhatIfQuota> reserveSimulation(String decisionKey) async =>
      const WhatIfQuota(allowed: true, used: 0, limit: 1, remaining: 1);

  @override
  Future<void> saveSimulationResult({
    required String simulationId,
    required Map<String, double> originalWeights,
    required Map<String, double> simulatedWeights,
    required List<Map<String, dynamic>> originalRanking,
    required List<Map<String, dynamic>> simulatedRanking,
  }) async {}

  @override
  Future<void> linkSimulationsToDecision({
    required String decisionKey,
    required String decisionHistoryId,
  }) async {}

  @override
  Future<List<WhatIfSimulationResult>> getResultsForDecision(
    String decisionHistoryId,
  ) async => const [];
}

class _RecordingDashboardRepository implements DashboardRepository {
  String? savedDraftId;
  String? savedTitle;
  List<String> savedOptions = const [];
  Map<String, bool> savedCriteria = const {};
  Map<String, double> savedPriorities = const {};

  @override
  Future<DashboardOverview> loadOverview() async =>
      const DashboardOverview.empty();

  @override
  Future<void> saveDraft({
    String? draftId,
    required String category,
    String? subcategory,
    required String title,
    required List<String> options,
    required Map<String, bool> criteria,
    required Map<String, double> priorities,
    required double progress,
    required String stepName,
  }) async {
    savedDraftId = draftId;
    savedTitle = title;
    savedOptions = List<String>.from(options);
    savedCriteria = Map<String, bool>.from(criteria);
    savedPriorities = Map<String, double>.from(priorities);
  }

  @override
  Future<void> deleteDraft(String id) async {}
}

class _DetailRepository implements DecisionHistoryRepository {
  _DetailRepository(this.payload);

  final Map<String, dynamic> payload;
  int createCalls = 0;

  @override
  Future<bool> canCreateDecisionToday() async => true;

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
    throw UnimplementedError();
  }

  @override
  Future<void> deleteDecisionHistory(String id) async {}

  @override
  Future<List<DecisionHistory>> getDecisionHistories() async => const [];

  @override
  Future<DecisionHistory?> getDecisionHistoryById(String id) async {
    final now = DateTime(2026, 12, 18);
    return DecisionHistory(
      id: id,
      userId: 'user-1',
      category: 'Education',
      subcategory: 'Course',
      title: 'Option B',
      score: 0.9,
      finalOption: 'Option B',
      decisionDate: now,
      priorities: const {'Price': 20.0, 'Quality': 80.0},
      createdAt: now,
      updatedAt: now,
      resultPayload: payload,
    );
  }

  @override
  Future<void> updateReviewAndRating({
    required String decisionHistoryId,
    required int rating,
    String? review,
  }) async {}
}
