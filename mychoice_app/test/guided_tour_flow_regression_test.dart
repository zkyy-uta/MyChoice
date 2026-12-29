import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/core/entities/user_plan.dart';
import 'package:mychoice_app/core/routes/app_routes_navigator.dart';
import 'package:mychoice_app/features/auth/domain/entities/user.dart'
    as app_user;
import 'package:mychoice_app/features/auth/domain/entities/session.dart';
import 'package:mychoice_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:mychoice_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:mychoice_app/features/dashboard/domain/entities/decision_draft.dart';
import 'package:mychoice_app/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:mychoice_app/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:mychoice_app/features/decision_history/presentation/providers/decision_history_provider.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_controller.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_overlay.dart';
import 'package:mychoice_app/features/guided_tour/guided_tour_target.dart';
import 'package:mychoice_app/screens/user/dashboard/dashboard_screen.dart';
import 'package:mychoice_app/screens/user/decision/create_decision_screen.dart';
import 'package:mychoice_app/screens/user/decision/result_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support/fake_decision_history_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'tour step 7 keeps Make a Decision visible; skip then Home keeps Create button',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final auth = AuthProvider(repository: _SignedInAuthRepository());
      await auth.initialized;
      final dashboard = DashboardProvider(
        repository: _FakeDashboardRepository(),
      );
      final history = DecisionHistoryProvider(
        repository: FakeDecisionHistoryRepository(),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<DashboardProvider>.value(value: dashboard),
            ChangeNotifierProvider<DecisionHistoryProvider>.value(
              value: history,
            ),
            ChangeNotifierProvider<GuidedTourController>(
              create: (_) => GuidedTourController(),
            ),
          ],
          child: MaterialApp(
            navigatorKey: appNavigatorKey,
            builder: (context, child) => GuidedTourHost(child: child!),
            routes: {
              '/dashboard': (_) => const DashboardScreen(),
              '/create-decision': (_) => const CreateDecisionScreen(),
              '/insight': (_) => const Scaffold(body: Text('Insight')),
              '/history': (_) => const Scaffold(body: Text('History')),
              '/profile': (_) => const Scaffold(body: Text('Profile')),
            },
            initialRoute: '/dashboard',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tour = tester
          .element(find.byType(GuidedTourHost))
          .read<GuidedTourController>();
      expect(tour.isActive, isTrue);
      expect(find.text('Welcome to MyChoice'), findsOneWidget);

      // Start the tour and open Create Decision from the highlighted button.
      await tester.tap(find.byKey(const Key('tour-next')));
      await tester.pumpAndSettle();
      expect(find.text('Create a new decision'), findsOneWidget);
      await tester.tap(find.text('Create New Decision'));
      await tester.pumpAndSettle();
      expect(tour.currentIndex, 2);
      expect(find.text('Choose a category'), findsOneWidget);

      // Category step waits for a real category selection.
      await tester.tap(find.text('Technology'));
      await tester.pumpAndSettle();
      expect(tour.currentIndex, 3);
      expect(find.text('Choose a subcategory'), findsOneWidget);

      // Subcategory step waits for a real subcategory selection.
      await tester.tap(find.text('Laptop'));
      await tester.pumpAndSettle();
      expect(tour.currentIndex, 4);
      expect(find.text('Add alternatives'), findsOneWidget);

      // Add two options to finish the options step.
      const optionA = 'Apple MacBook Pro 14" (M3 Pro)';
      const optionB = 'Apple MacBook Air 13" (M3)';
      await tester.ensureVisible(find.text(optionA));
      await tester.pumpAndSettle();
      await tester.tap(find.text(optionA));
      await tester.pumpAndSettle();
      var addDetail = find.byKey(const Key('add-option-from-detail'));
      await tester.ensureVisible(addDetail);
      await tester.pumpAndSettle();
      await tester.tap(addDetail);
      await tester.pumpAndSettle();
      final another = find.byKey(const Key('select-another-option'));
      if (another.evaluate().isNotEmpty) {
        await tester.ensureVisible(another);
        await tester.pumpAndSettle();
        await tester.tap(another);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text(optionB));
      await tester.pumpAndSettle();
      await tester.tap(find.text(optionB));
      await tester.pumpAndSettle();
      addDetail = find.byKey(const Key('add-option-from-detail'));
      await tester.ensureVisible(addDetail);
      await tester.pumpAndSettle();
      await tester.tap(addDetail);
      await tester.pumpAndSettle();
      expect(tour.currentIndex, 5);
      expect(find.text('Choose evaluation criteria'), findsOneWidget);

      // Select one criterion.
      final firstCriterion = find.byType(CheckboxListTile).first;
      await tester.tap(firstCriterion, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tour.currentIndex, 6);
      expect(find.text('Set priority weights'), findsOneWidget);

      // Confirm the weights (total 100%).
      final priorityFields = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.key.toString().contains('priority-input-'),
      );
      final fields = tester.widgetList<TextField>(priorityFields).toList();
      expect(fields.length, greaterThanOrEqualTo(2));
      final firstValue = double.parse(
        fields.first.controller!.text.replaceAll(',', '.'),
      );
      final secondValue = double.parse(
        fields[1].controller!.text.replaceAll(',', '.'),
      );
      // Move 1% from the first weight to the second so the total reaches 100%.
      await tester.enterText(
        priorityFields.at(0),
        (firstValue - 1).toStringAsFixed(0),
      );
      await tester.pump();
      expect(tour.currentIndex, 6);
      await tester.enterText(
        priorityFields.at(1),
        (secondValue + 1).toStringAsFixed(0),
      );
      await tester.pumpAndSettle();
      expect(tour.currentIndex, 7);
      expect(find.text('Calculate the result'), findsOneWidget);

      // The highlighted Make a Decision button is scrolled into view and is
      // not covered by the tour card.
      final screen = tester.getSize(find.byType(MaterialApp));
      final button = tester.getRect(find.text('Make a Decision'));
      expect(button.top, greaterThanOrEqualTo(0));
      expect(button.bottom, lessThanOrEqualTo(screen.height));
      expect(find.text("Make a Decision").hitTestable(), findsOneWidget);

      final card = tester.getRect(
        find
            .ancestor(
              of: find.text('Calculate the result'),
              matching: find.byType(Container),
            )
            .first,
      );
      final overlaps =
          card.top < button.bottom && card.bottom > button.top;
      expect(overlaps, isFalse);
      expect(card.top, greaterThanOrEqualTo(0));
      expect(card.bottom, lessThanOrEqualTo(screen.height));

      // Tapping Make a Decision opens the review dialog without the tour card
      // covering it. Closing the dialog brings the tour card back.
      await tester.tap(find.text('Make a Decision'));
      await tester.pumpAndSettle();
      expect(find.text('Almost done! 🎉'), findsOneWidget);
      expect(find.byKey(const Key('tour-next')), findsNothing);
      expect(tour.isActive, isTrue);
      expect(tour.currentIndex, 7);
      await tester.tap(find.text('Edit Data'));
      await tester.pumpAndSettle();
      expect(find.text('Calculate the result'), findsOneWidget);
      expect(tour.showOverlay, isTrue);

      // Skip the tour.
      await tester.tap(find.byKey(const Key('tour-skip')));
      await tester.pumpAndSettle();
      expect(tour.isActive, isFalse);
      expect(find.text('Calculate the result'), findsNothing);

      // Return to Home through the bottom navigation. A draft was started, so
      // the app asks to save it before leaving.
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      if (find.text('Save & leave').evaluate().isNotEmpty) {
        await tester.tap(find.text('Save & leave'));
        await tester.pumpAndSettle();
      }

      // The Create New Decision button is present and tappable on Dashboard.
      expect(tester.takeException(), isNull);
      expect(find.text('Create New Decision').hitTestable(), findsOneWidget);
      expect(
        find.widgetWithText(ElevatedButton, 'Create New Decision').hitTestable(),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'result screen shows tour steps 9/10 and 10/10 and Finish closes the tour',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = GuidedTourController();
      await controller.maybeStart('result-user');
      controller.next();
      controller.onAction(GuidedTourController.actionOpenCreate);
      controller.onAction(GuidedTourController.actionCategorySelected);
      controller.onAction(GuidedTourController.actionSubcategorySelected);
      controller.onAction(GuidedTourController.actionOptionsAdded);
      controller.onAction(GuidedTourController.actionCriteriaSelected);
      controller.onAction(GuidedTourController.actionPrioritiesSet);
      expect(controller.currentIndex, 7);

      await tester.pumpWidget(
        ChangeNotifierProvider<GuidedTourController>.value(
          value: controller,
          child: MaterialApp(
            builder: (context, child) => GuidedTourHost(child: child!),
            home: const ResultScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Opening the result page advances the tour to step 9/10.
      expect(controller.currentIndex, 8);
      expect(find.text('See the ranking and result'), findsOneWidget);
      expect(find.text('9/10'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(
        GuidedTourTargetRegistry.contextFor(GuidedTourKeys.resultRanking),
        isNotNull,
      );

      await tester.tap(find.byKey(const Key('tour-next')));
      await tester.pumpAndSettle();

      // Step 10/10 highlights the result actions and offers Finish.
      expect(controller.currentIndex, 9);
      expect(find.text('See the comparison and explanation'), findsOneWidget);
      expect(find.text('10/10'), findsOneWidget);
      expect(find.text('Finish'), findsOneWidget);
      expect(
        GuidedTourTargetRegistry.contextFor(GuidedTourKeys.resultActions),
        isNotNull,
      );

      await tester.tap(find.byKey(const Key('tour-next')));
      await tester.pumpAndSettle();

      // Finish closes the tour and removes the overlay.
      expect(controller.isActive, isFalse);
      expect(find.text('See the comparison and explanation'), findsNothing);
      expect(find.byKey(const Key('tour-next')), findsNothing);
      expect(tester.takeException(), isNull);
      controller.dispose();
    },
  );
}

class _SignedInAuthRepository implements AuthRepository {
  @override
  Future<AuthResult?> getCurrentUser() async => AuthResult(
    user: app_user.User(
      id: 'tour-user',
      email: 'tour@example.com',
      name: 'Tour User',
      role: app_user.UserRole.basic,
      plan: UserPlan.forTier(UserPlanTier.basic),
      createdAt: DateTime(2026),
    ),
    session: Session(
      token: 'token',
      expiresAt: DateTime(2027),
      createdAt: DateTime(2026),
    ),
  );

  @override
  Future<AuthResult> login(String email, String password) =>
      throw UnimplementedError();

  @override
  Future<bool> signInWithGoogle() async => false;

  @override
  Future<void> logout() async {}

  @override
  Future<AuthResult> register(RegistrationData data) =>
      throw UnimplementedError();

  @override
  Future<void> requestPasswordReset(String email) async {}

  @override
  Future<void> verifyPasswordResetCode(String email, String code) async {}

  @override
  Future<void> updatePassword(String password) async {}

  @override
  Future<void> deleteAccount() async {}
}

class _FakeDashboardRepository implements DashboardRepository {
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
  }) async {}

  @override
  Future<void> deleteDraft(String id) async {}
}
