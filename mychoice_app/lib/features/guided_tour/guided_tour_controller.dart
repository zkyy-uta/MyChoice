import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/routes/app_routes_navigator.dart';
import 'guided_tour_status_repository.dart';

/// Identifiers for the real UI elements highlighted by the guided tour.
/// Each target registers itself through [GuidedTourTarget] in
/// `guided_tour_target.dart`.
class GuidedTourKeys {
  const GuidedTourKeys._();

  static const dashboardCreateButton = 'dashboard-create-button';
  static const categorySection = 'category-section';
  static const subcategorySection = 'subcategory-section';
  static const optionsSection = 'options-section';
  static const criteriaSection = 'criteria-section';
  static const prioritiesSection = 'priorities-section';
  static const makeDecisionButton = 'make-decision-button';
  static const resultRanking = 'result-ranking';
  static const resultActions = 'result-actions';
}

class GuidedTourStep {
  const GuidedTourStep({
    required this.title,
    required this.description,
    this.targetKey,
    this.route,
    this.actionHint,
    this.requiresAction = false,
  });

  final String title;
  final String description;
  final String? targetKey;
  final String? route;
  final String? actionHint;

  /// When true, the Next button waits until the user completes the real action.
  final bool requiresAction;
}

/// Controller for the interactive first-time onboarding tour.
/// The tour runs on top of the real MyChoice screens, uses real GlobalKeys,
/// and saves completion per user so it only opens automatically once.
class GuidedTourController extends ChangeNotifier {
  GuidedTourController({GuidedTourStatusRepository? statusRepository})
    : _statusRepository = statusRepository;

  final GuidedTourStatusRepository? _statusRepository;

  static const String _prefsPrefix = 'guided_tour_completed_';
  static const String actionOpenCreate = 'open-create';
  static const String actionCategorySelected = 'category-selected';
  static const String actionSubcategorySelected = 'subcategory-selected';
  static const String actionOptionsAdded = 'options-added';
  static const String actionCriteriaSelected = 'criteria-selected';
  static const String actionPrioritiesSet = 'priorities-set';
  static const String actionResultOpened = 'result-opened';

  bool _active = false;
  bool _obscured = false;
  int _index = 0;
  String? _userId;
  String? _checkedFor;

  bool get isActive => _active;

  /// True while the tour overlay should be hidden, for example under a
  /// dialog. The tour stays active and returns to its current step after.
  bool get showOverlay => _active && !_obscured;
  int get currentIndex => _index;
  GuidedTourStep get currentStep => steps[_index];
  int get stepCount => steps.length;

  static final List<GuidedTourStep> steps = [
    GuidedTourStep(
      title: 'Welcome to MyChoice',
      description:
          'MyChoice helps you choose with more confidence. You compare several '
          'options using your own criteria and priority weights, then see the '
          'best ranking and the reasons behind it.',
      actionHint:
          'This tour shows you how to create a decision right on the app '
          'pages. Tap "Next" to start.',
    ),
    GuidedTourStep(
      title: 'Create a new decision',
      description:
          'Tap the Create New Decision button to start your first decision.',
      targetKey: GuidedTourKeys.dashboardCreateButton,
      route: '/dashboard',
      actionHint: 'Tap the highlighted button to open the decision page.',
    ),
    GuidedTourStep(
      title: 'Choose a category',
      description:
          'Choose the category that fits, such as Technology. This choice sets '
          'the available subcategories, alternatives, and criteria.',
      targetKey: GuidedTourKeys.categorySection,
      route: '/create-decision',
      requiresAction: true,
      actionHint: 'Tap a category to continue the tour.',
    ),
    GuidedTourStep(
      title: 'Choose a subcategory',
      description:
          'Choose a subcategory such as Laptop. The subcategory sets the list '
          'of alternatives and criteria you can use.',
      targetKey: GuidedTourKeys.subcategorySection,
      route: '/create-decision',
      requiresAction: true,
      actionHint: 'Tap a subcategory to continue the tour.',
    ),
    GuidedTourStep(
      title: 'Add alternatives',
      description:
          'Choose at least two alternatives from the list. Tap an alternative '
          'to see its details, then tap Add Option to add it to the '
          'comparison.',
      targetKey: GuidedTourKeys.optionsSection,
      route: '/create-decision',
      requiresAction: true,
      actionHint: 'Add at least two alternatives to continue the tour.',
    ),
    GuidedTourStep(
      title: 'Choose evaluation criteria',
      description:
          'Check the criteria that matter to you, such as Price, Performance, '
          'or Battery. These criteria are used to score each alternative.',
      targetKey: GuidedTourKeys.criteriaSection,
      route: '/create-decision',
      requiresAction: true,
      actionHint: 'Check at least one criterion to continue the tour.',
    ),
    GuidedTourStep(
      title: 'Set priority weights',
      description:
          'Enter a percentage for each criterion. The total must be 100%. A '
          'criterion with a higher percentage has more effect on the result.',
      targetKey: GuidedTourKeys.prioritiesSection,
      route: '/create-decision',
      requiresAction: true,
      actionHint: 'Set the weights until the total is 100% to continue the tour.',
    ),
    GuidedTourStep(
      title: 'Calculate the result',
      description:
          'Tap Make a Decision after the alternatives and priorities are '
          'complete. MyChoice will calculate the ranking with the SAW method.',
      targetKey: GuidedTourKeys.makeDecisionButton,
      route: '/create-decision',
      requiresAction: true,
      actionHint: 'Tap Make a Decision in the app to continue the tour.',
    ),
    GuidedTourStep(
      title: 'See the ranking and result',
      description:
          'This page shows the final ranking of your alternatives. The highest '
          'score is the top recommendation based on the priorities you chose.',
      targetKey: GuidedTourKeys.resultRanking,
      requiresAction: false,
    ),
    GuidedTourStep(
      title: 'See the comparison and explanation',
      description:
          'Use View Comparison to see the data for each alternative, Analysis '
          'Details to understand the result, and What-If to try other '
          'priorities without changing the original decision.',
      targetKey: GuidedTourKeys.resultActions,
      requiresAction: false,
    ),
  ];

  String _prefsKey(String userId) => '$_prefsPrefix${userId.isEmpty ? 'user' : userId}';

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<void> _cacheCompleted(SharedPreferences? prefs, String id) async {
    try {
      await prefs?.setBool(_prefsKey(id), true);
    } catch (_) {
      // Local cache is optional; the database is the source of truth.
    }
  }

  /// Auto-start the tour once for a user that has not completed it yet.
  ///
  /// Completion status is stored per account in the database. The old local
  /// preference is only used to migrate users who already finished the tour
  /// before the status moved to the database.
  Future<void> maybeStart(String? userId) async {
    if (_active) return;
    final id = userId ?? '';
    if (_checkedFor == id) return;
    _checkedFor = id;
    final prefs = await _prefs();
    final legacyDone = prefs?.getBool(_prefsKey(id)) == true;
    final repository = _statusRepository;
    if (repository != null) {
      try {
        final serverDone = await repository.isCompleted();
        if (serverDone) {
          await _cacheCompleted(prefs, id);
          return;
        }
        if (legacyDone) {
          // Existing user completed the tour before completion was saved in
          // the database. Copy the local status to the account once.
          try {
            await repository.markCompleted();
          } catch (_) {
            // Retried on the next login while the local flag stays true.
          }
          await _cacheCompleted(prefs, id);
          return;
        }
      } catch (_) {
        // Do not show the tour again when the status cannot be checked; the
        // next login will check the server again.
        return;
      }
    } else if (legacyDone) {
      return;
    }
    _userId = id;
    _index = 0;
    _obscured = false;
    _active = true;
    notifyListeners();
  }

  Future<void> _markCompleted() async {
    final id = _userId ?? '';
    _checkedFor = id;
    try {
      await _statusRepository?.markCompleted();
    } catch (_) {
      // A local cache below keeps the tour closed for this device.
    }
    final prefs = await _prefs();
    await _cacheCompleted(prefs, id);
  }

  Future<void> skip() => _close();

  Future<void> finish() => _close();

  Future<void> _close() async {
    _active = false;
    _obscured = false;
    notifyListeners();
    await _markCompleted();
  }

  /// Hide the overlay while a dialog is open so the dialog stays readable and
  /// interactive. The tour stays active at the same step.
  void suspendOverlay() {
    if (!_active || _obscured) return;
    _obscured = true;
    notifyListeners();
  }

  /// Show the overlay again after a dialog closes without moving forward.
  void resumeOverlay() {
    if (!_obscured) return;
    _obscured = false;
    notifyListeners();
  }

  void _syncRoute(GuidedTourStep step) {
    final navigator = appNavigatorKey.currentState;
    final route = step.route;
    if (navigator == null || route == null) return;
    if (route == '/dashboard') {
      if (_currentRouteName(navigator) != '/dashboard') {
        navigator.pushNamedAndRemoveUntil('/dashboard', (value) => false);
      }
    } else if (route == '/create-decision') {
      // Only push when the current page is not already Create Decision.
      final current = _currentRouteName(navigator);
      if (current != '/create-decision') {
        navigator.pushNamed('/create-decision');
      }
    }
  }

  String? _currentRouteName(NavigatorState navigator) {
    String? name;
    navigator.popUntil((route) {
      name = route.settings.name;
      return true;
    });
    return name;
  }

  void next() {
    final step = currentStep;
    if (step.requiresAction) return;
    if (_index >= steps.length - 1) {
      finish();
      return;
    }
    _index += 1;
    _syncRoute(currentStep);
    notifyListeners();
  }

  void previous() {
    if (_index == 0) return;
    // Result steps stay on the result page; go back to the last step before
    // the result so the highlighted element exists again.
    var target = _index - 1;
    if (_index >= 8) target = 6;
    _index = target;
    _syncRoute(currentStep);
    notifyListeners();
  }

  /// Called when the user performs an action highlighted by the tour.
  void onAction(String action) {
    if (!_active) return;
    final nextIndex = switch (action) {
      actionOpenCreate when _index == 1 => 2,
      actionCategorySelected when _index == 2 => 3,
      actionSubcategorySelected when _index == 3 => 4,
      actionOptionsAdded when _index == 4 => 5,
      actionCriteriaSelected when _index == 5 => 6,
      actionPrioritiesSet when _index == 6 => 7,
      actionResultOpened when _index <= 7 => 8,
      _ => null,
    };
    if (nextIndex == null) return;
    _index = nextIndex;
    _obscured = false;
    notifyListeners();
  }
}
