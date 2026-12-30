import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/decision_history/domain/entities/decision_history.dart';
import 'package:mychoice_app/features/decision_history/domain/repositories/decision_history_repository.dart';
import 'package:mychoice_app/features/decision_history/presentation/providers/decision_history_provider.dart';
import 'package:mychoice_app/screens/user/decision/result_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('back arrow asks before leaving and saves after Yes', (
    tester,
  ) async {
    final repository = _RecordingRepository();
    await _pumpResultPage(tester, repository);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Are you sure you want to exit?'), findsOneWidget);
    expect(repository.savedCount, 0);

    await tester.tap(find.byKey(const Key('result-exit-confirm')));
    await tester.pumpAndSettle();

    expect(repository.savedCount, 1);
    expect(find.text('Decision Results'), findsNothing);
    expect(find.text('Open Results'), findsOneWidget);
  });

  testWidgets('back arrow stays on results when Cancel is pressed', (
    tester,
  ) async {
    final repository = _RecordingRepository();
    await _pumpResultPage(tester, repository);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('result-exit-cancel')));
    await tester.pumpAndSettle();

    expect(repository.savedCount, 0);
    expect(find.text('Decision Results'), findsOneWidget);
    expect(find.text('Open Results'), findsNothing);
  });

  testWidgets(
    'phone back button asks, then saves the decision to history before leaving',
    (tester) async {
      final repository = _RecordingRepository();
      await _pumpResultPage(tester, repository);

      final dynamic appState = tester.state(find.byType(WidgetsApp));
      await appState.didPopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Are you sure you want to exit?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('result-exit-confirm')));
      await tester.pumpAndSettle();

      expect(repository.savedCount, 1);
      expect(find.text('Decision Results'), findsNothing);
      expect(find.text('Open Results'), findsOneWidget);
    },
  );

  testWidgets('two quick back taps save the decision only once', (
    tester,
  ) async {
    final repository = _RecordingRepository();
    await _pumpResultPage(tester, repository);

    // Ketukan kedua terjadi saat dialog konfirmasi masih terbuka.
    await tester.tap(find.byTooltip('Back'));
    await tester.tap(find.byTooltip('Back'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Are you sure you want to exit?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('result-exit-confirm')));
    await tester.pumpAndSettle();

    expect(repository.savedCount, 1);
    expect(find.text('Open Results'), findsOneWidget);
  });
}

Future<void> _pumpResultPage(
  WidgetTester tester,
  _RecordingRepository repository,
) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => DecisionHistoryProvider(repository: repository),
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ResultScreen()),
              ),
              child: const Text('Open Results'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Open Results'));
  await tester.pumpAndSettle();
}

class _RecordingRepository implements DecisionHistoryRepository {
  int savedCount = 0;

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
    savedCount++;
    final now = DateTime.now();
    return DecisionHistory(
      id: 'history-$savedCount',
      userId: 'user-1',
      category: category,
      subcategory: subcategory,
      title: title,
      score: score,
      finalOption: finalOption,
      decisionDate: decisionDate ?? now,
      priorities: priorities ?? const {},
      createdAt: now,
      updatedAt: now,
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
