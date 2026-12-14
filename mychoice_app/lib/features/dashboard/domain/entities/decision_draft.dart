import '../../../decision_history/domain/entities/decision_history.dart';

/// Progres keputusan yang disimpan ketika user meninggalkan halaman
/// Create New Decision. Ditampilkan di dasbor sebagai "Continue Your Decision".
class DecisionDraft {
  const DecisionDraft({
    required this.id,
    required this.category,
    this.subcategory,
    required this.title,
    required this.options,
    required this.criteria,
    required this.priorities,
    required this.progress,
    required this.stepName,
    required this.updatedAt,
  });

  final String id;
  final String category;
  final String? subcategory;
  final String title;
  final List<String> options;
  final Map<String, bool> criteria;
  final Map<String, double> priorities;
  final double progress;
  final String stepName;
  final DateTime updatedAt;

  int get percent => (progress * 100).round();

  factory DecisionDraft.fromMap(Map<String, dynamic> map) {
    final rawOptions = map['options'];
    final rawCriteria = map['criteria'];
    final rawPriorities = map['priorities'];

    return DecisionDraft(
      id: map['id'] as String,
      category: (map['category'] ?? '') as String,
      subcategory: map['subcategory'] as String?,
      title: (map['title'] ?? '') as String,
      options: rawOptions is List
          ? rawOptions.map((value) => value.toString()).toList()
          : const [],
      criteria: rawCriteria is Map
          ? rawCriteria.map(
              (key, value) => MapEntry(key.toString(), value == true),
            )
          : const {},
      priorities: rawPriorities is Map
          ? rawPriorities.map(
              (key, value) => MapEntry(
                key.toString(),
                (value as num?)?.toDouble() ?? 0.0,
              ),
            )
          : const {},
      progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
      stepName: (map['step_name'] as String?) ?? 'In progress',
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Ringkasan dasbor user: jumlah keputusan, pemakaian What-If, jumlah ulasan,
/// draft yang belum selesai, dan keputusan terbaru.
class DashboardOverview {
  const DashboardOverview({
    required this.decisionCount,
    required this.whatIfCount,
    required this.reviewCount,
    required this.drafts,
    required this.recentDecisions,
  });

  const DashboardOverview.empty()
    : decisionCount = 0,
      whatIfCount = 0,
      reviewCount = 0,
      drafts = const [],
      recentDecisions = const [];

  final int decisionCount;
  final int whatIfCount;
  final int reviewCount;
  final List<DecisionDraft> drafts;
  final List<DecisionHistory> recentDecisions;
}
