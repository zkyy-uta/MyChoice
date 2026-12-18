import 'package:flutter/foundation.dart';

import '../../domain/entities/decision_draft.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Provider dasbor user. Memuat ringkasan dari backend (Supabase) untuk
/// paket Basic maupun Premium.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider({required DashboardRepository repository})
    : _repository = repository;

  final DashboardRepository _repository;

  DashboardOverview _overview = const DashboardOverview.empty();
  bool _isLoading = false;
  String? _error;

  DashboardOverview get overview => _overview;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasLoaded => _hasLoaded;
  bool _hasLoaded = false;

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }
    try {
      _overview = await _repository.loadOverview();
      _error = null;
      _hasLoaded = true;
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveDraft({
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
    try {
      await _repository.saveDraft(
        draftId: draftId,
        category: category,
        subcategory: subcategory,
        title: title,
        options: options,
        criteria: criteria,
        priorities: priorities,
        progress: progress,
        stepName: stepName,
      );
      await load(showLoading: false);
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteDraft(String id) async {
    try {
      await _repository.deleteDraft(id);
      _overview = DashboardOverview(
        decisionCount: _overview.decisionCount,
        whatIfCount: _overview.whatIfCount,
        reviewCount: _overview.reviewCount,
        drafts: _overview.drafts.where((draft) => draft.id != id).toList(),
        recentDecisions: _overview.recentDecisions,
      );
    } catch (error) {
      _error = error.toString();
    }
    notifyListeners();
  }
}
