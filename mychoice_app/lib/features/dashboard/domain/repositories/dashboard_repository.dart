import '../entities/decision_draft.dart';

/// Sumber data dasbor user (Basic & Premium).
abstract class DashboardRepository {
  /// Memuat ringkasan dasbor: jumlah keputusan, What-If, ulasan, draft, dan
  /// keputusan terbaru milik user yang sedang login.
  Future<DashboardOverview> loadOverview();

  /// Simpan (atau perbarui) draft keputusan untuk kategori + subkategori ini.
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
  });

  /// Hapus draft milik user.
  Future<void> deleteDraft(String id);
}
