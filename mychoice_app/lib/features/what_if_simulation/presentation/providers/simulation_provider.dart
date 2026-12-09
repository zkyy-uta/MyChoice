import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/priority_setting/domain/usecases/auto_balance_usecase.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/entities/what_if_quota.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/repositories/what_if_usage_repository.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/usecases/recalculate_simulation_usecase.dart';

/// Provider managing What-If simulation state.
/// Keeps an immutable snapshot of the original result/weights and lets the
/// user adjust weights independently, triggering debounced recalculations.
class SimulationProvider extends ChangeNotifier {
  final RecalculateSimulationUseCase _recalculateUseCase;
  final AutoBalanceUseCase _autoBalanceUseCase;
  final WhatIfUsageRepository? _usageRepository;

  // ── Original (read-only) state ────────────────────────────────────────────
  DecisionResult? _originalResult;
  Map<String, double> _originalWeights = {};
  DecisionMatrix? _originalMatrix;
  Map<String, Criterion> _criteriaMap = {};

  // ── Simulation state ───────────────────────────────────────────────────────
  Map<String, double> _simulatedWeights = {};
  DecisionResult? _simulatedResult;

  /// Bobot yang dipakai untuk hasil simulasi terakhir. Disimpan terpisah agar
  /// jatah What-If mencatat prioritas yang benar-benar dihitung.
  Map<String, double> _simulatedResultWeights = {};
  bool _isCalculating = false;
  String? _error;
  String _category = 'Technology';
  String _subcategory = 'Decision';

  /// altId → rank delta (positive = improved, negative = worsened)
  Map<String, int> _rankChanges = {};

  // ── Kuota simulasi per keputusan (Basic 1x, Premium 3x) ─────────────────
  String _decisionKey = '';
  WhatIfQuota? _quota;
  String? _quotaError;
  String? _activeSimulationId;

  /// Kumpulan prioritas yang benar-benar dipakai sebagai What-If untuk
  /// keputusan ini. Dipakai untuk memperingatkan user bila ia mengulang
  /// prioritas yang sama (tiap What-If harus memakai prioritas berbeda).
  /// Hanya diisi saat jatah simulasi diambil, bukan saat slider digeser.
  final List<Map<String, double>> _usedWeightSets = [];

  // ── Debounce timer ─────────────────────────────────────────────────────────
  Timer? _debounceTimer;

  SimulationProvider({
    required RecalculateSimulationUseCase recalculateUseCase,
    required AutoBalanceUseCase autoBalanceUseCase,
    WhatIfUsageRepository? usageRepository,
  }) : _recalculateUseCase = recalculateUseCase,
       _autoBalanceUseCase = autoBalanceUseCase,
       _usageRepository = usageRepository;

  // ── Getters ────────────────────────────────────────────────────────────────
  DecisionResult? get originalResult => _originalResult;
  Map<String, double> get originalWeights => Map.unmodifiable(_originalWeights);
  Map<String, double> get simulatedWeights =>
      Map.unmodifiable(_simulatedWeights);
  DecisionResult? get simulatedResult => _simulatedResult;
  bool get isCalculating => _isCalculating;
  String? get error => _error;
  String get category => _category;
  String get subcategory => _subcategory;
  Map<String, int> get rankChanges => Map.unmodifiable(_rankChanges);
  String get decisionKey => _decisionKey;

  /// Jumlah What-If yang sudah dipakai untuk keputusan ini.
  int get simulationCount => _usedWeightSets.length;
  WhatIfQuota? get quota => _quota;
  String? get quotaError => _quotaError;

  /// True selama kuota simulasi untuk keputusan ini masih tersedia.
  bool get hasQuotaRemaining => _quota == null || _quota!.remaining > 0;

  /// True bila bobot simulasi sekarang sama dengan prioritas asli atau sama
  /// dengan salah satu simulasi yang sudah dipakai untuk keputusan ini.
  bool usesSamePrioritiesAsPrevious() {
    if (_isSameWeights(_simulatedWeights, _originalWeights)) return true;
    return _usedWeightSets.any(
      (weights) => _isSameWeights(_simulatedWeights, weights),
    );
  }

  static bool _isSameWeights(Map<String, double> a, Map<String, double> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      final other = b[entry.key];
      if (other == null) return false;
      if ((entry.value - other).abs() >= 0.5) return false;
    }
    return true;
  }

  double get totalSimulatedWeight =>
      _simulatedWeights.values.fold(0.0, (sum, w) => sum + w);

  // ── Initialisation ─────────────────────────────────────────────────────────

  /// Set up the provider with the original decision data.
  /// Call this before navigating to the What-If screen.
  void initialize({
    required DecisionResult originalResult,
    required DecisionMatrix matrix,
    required Map<String, Criterion> criteriaMap,
    required Map<String, double> originalWeights,
    String category = 'Technology',
    String subcategory = 'Decision',
    String? decisionKey,
  }) {
    _originalResult = originalResult;
    _originalMatrix = matrix;
    _criteriaMap = criteriaMap;
    _category = category;
    _subcategory = subcategory;
    // Deep-copy so mutations never touch the originals
    _originalWeights = Map<String, double>.from(originalWeights);
    _simulatedWeights = Map<String, double>.from(originalWeights);
    _simulatedResult = null;
    _simulatedResultWeights = {};
    _rankChanges = {};
    _isCalculating = false;
    _error = null;
    _quota = null;
    _quotaError = null;
    _activeSimulationId = null;
    // Daftar prioritas terpakai dipertahankan selama keputusan sama, supaya
    // What-If kedua dan ketiga masih menolak prioritas yang sudah dipakai.
    final newDecisionKey = decisionKey ?? _buildDecisionKey();
    if (newDecisionKey != _decisionKey) _usedWeightSets.clear();
    _decisionKey = newDecisionKey;
    _debounceTimer?.cancel();
    notifyListeners();
  }

  /// Cadangan bila pemanggil tidak memberi kunci keputusan. Sidik jari ini
  /// tidak unik per keputusan, jadi layar hasil selalu mengirim kunci dari
  /// [newDecisionKey] supaya kuota dihitung per keputusan.
  String _buildDecisionKey() {
    final names =
        _originalResult!.ranking
            .map((ranked) => ranked.alternative.name.trim().toLowerCase())
            .toList()
          ..sort();
    final source = '$_category|$_subcategory|${names.join('~')}';
    // FNV-1a 32-bit. Sengaja tidak memakai FNV-1a 64-bit karena Dart web
    // (dart2js) menyimpan int sebagai double: literal 64-bit tidak bisa
    // direpresentasikan tepat dan gagal dikompilasi untuk `flutter run -d
    // chrome/edge`. Perkalian dipecah per 16-bit agar hasil antara tetap di
    // bawah 2^53, sehingga hash sama di web maupun native.
    const prime = 0x01000193;
    var hash = 0x811c9dc5;
    for (final unit in source.codeUnits) {
      hash ^= unit;
      final low = (hash & 0xffff) * prime;
      final high = (((hash >> 16) & 0xffff) * prime) & 0xffff;
      hash = (low + (high << 16)) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  /// Ambil sisa kuota tanpa memakai jatah.
  Future<void> refreshQuota() async {
    final repository = _usageRepository;
    if (repository == null || _decisionKey.isEmpty) return;
    try {
      _quota = await repository.getQuota(_decisionKey);
      _quotaError = null;
    } catch (error) {
      _quotaError = error.toString();
    }
    notifyListeners();
  }

  /// Pakai satu jatah simulasi. Mengembalikan false bila kuota paket habis.
  /// Prioritas yang dipakai dicatat di sini, sehingga tidak ada lagi jalur
  /// lain yang bisa mencatat prioritas tanpa jatah (penyebab peringatan palsu
  /// "Same priorities as before").
  Future<bool> reserveSimulation() async {
    final repository = _usageRepository;
    if (repository == null || _decisionKey.isEmpty) {
      _recordUsedPriorities();
      return true;
    }
    try {
      final quota = await repository.reserveSimulation(_decisionKey);
      _quota = quota;
      _quotaError = null;
      _activeSimulationId = quota.allowed ? quota.simulationId : null;
      if (quota.allowed) _recordUsedPriorities();
      notifyListeners();
      return quota.allowed;
    } catch (error) {
      // Kuota server belum tersedia (mis. migration belum dijalankan);
      // simulasi tetap boleh berjalan daripada memblokir fitur.
      _quotaError = error.toString();
      _recordUsedPriorities();
      notifyListeners();
      return true;
    }
  }

  /// Pakai satu jatah What-If untuk hasil simulasi yang sedang tampil, lalu
  /// simpan hasilnya untuk riwayat keputusan. Dipanggil saat user menekan
  /// "Try Another Scenario", bukan saat simulasi dihitung.
  Future<bool> commitSimulation() async {
    final simulated = _simulatedResult;
    if (simulated == null) return false;

    final allowed = await reserveSimulation();
    if (!allowed) return false;

    await _persistSimulationResult(simulated);
    notifyListeners();
    return true;
  }

  /// Catat prioritas yang dipakai untuk satu jatah simulasi. Salinan dibuat
  /// agar perubahan slider berikutnya tidak mengubah catatan ini.
  void _recordUsedPriorities() {
    final weights = _simulatedResultWeights.isNotEmpty
        ? _simulatedResultWeights
        : _simulatedWeights;
    if (weights.isEmpty) return;
    _usedWeightSets.add(Map<String, double>.from(weights));
  }

  /// Tautkan hasil simulasi keputusan ini ke riwayat keputusan yang baru
  /// disimpan, supaya detail history bisa menampilkannya.
  Future<void> linkToDecision(String decisionHistoryId) async {
    final repository = _usageRepository;
    if (repository == null || _decisionKey.isEmpty) return;
    try {
      await repository.linkSimulationsToDecision(
        decisionKey: _decisionKey,
        decisionHistoryId: decisionHistoryId,
      );
    } catch (_) {
      // Tautan boleh gagal tanpa membatalkan penyimpanan keputusan.
    }
  }

  // ── Weight adjustment ──────────────────────────────────────────────────────

  /// Update a single criterion weight and schedule a debounced recalculation.
  void adjustWeight(String critId, double newValue) {
    _simulatedWeights[critId] = newValue;
    notifyListeners();
    _scheduleRecalculation();
  }

  /// Auto-balance all simulated weights so they sum to 100%.
  void autoBalance() {
    _simulatedWeights = _autoBalanceUseCase(_simulatedWeights);
    notifyListeners();
    _scheduleRecalculation();
  }

  /// Restore simulated weights to the original values.
  void resetToOriginal() {
    _simulatedWeights = Map<String, double>.from(_originalWeights);
    _simulatedResult = null;
    _simulatedResultWeights = {};
    _rankChanges = {};
    _error = null;
    _debounceTimer?.cancel();
    notifyListeners();
  }

  /// Sum of all simulated weights (convenience alias kept for consumers).
  double getWeightSum() => totalSimulatedWeight;

  /// Hapus hasil simulasi terakhir tanpa mengubah prioritas, kuota, atau
  /// catatan prioritas terpakai. Dipakai saat user menutup layar What-If,
  /// supaya tidak ada layar lain yang menampilkan ranking simulasi lama.
  void clearSimulationOutput() {
    if (_simulatedResult == null && _rankChanges.isEmpty) return;
    _simulatedResult = null;
    _simulatedResultWeights = {};
    _rankChanges = {};
    notifyListeners();
  }

  // ── Recalculation ──────────────────────────────────────────────────────────

  void _scheduleRecalculation() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), recalculate);
  }

  /// Trigger recalculation immediately (bypasses debounce).
  Future<void> recalculate() async {
    if (_originalMatrix == null || _originalResult == null) return;

    _debounceTimer?.cancel();
    _isCalculating = true;
    _error = null;
    _simulatedResult = null;
    _rankChanges = {};
    notifyListeners();

    try {
      final result = await _recalculateUseCase(
        matrix: _originalMatrix!,
        simulatedWeights: Map<String, double>.from(_simulatedWeights),
        criteriaMap: _criteriaMap,
      );

      _simulatedResult = result;
      _simulatedResultWeights = Map<String, double>.from(_simulatedWeights);
      _rankChanges = _computeRankChanges(result);
    } catch (error) {
      _error = error.toString();
    } finally {
      _isCalculating = false;
      notifyListeners();
    }
  }

  /// Simpan bobot dan peringkat simulasi yang baru dihitung. Tidak boleh
  /// menggagalkan simulasi bila penyimpanan gagal.
  Future<void> _persistSimulationResult(DecisionResult simulated) async {
    final repository = _usageRepository;
    final simulationId = _activeSimulationId;
    if (repository == null || simulationId == null) return;

    _activeSimulationId = null;
    try {
      await repository.saveSimulationResult(
        simulationId: simulationId,
        originalWeights: _originalWeights,
        simulatedWeights: _simulatedResultWeights,
        originalRanking: _rankingPayload(_originalResult),
        simulatedRanking: _rankingPayload(simulated),
      );
    } catch (_) {
      // Hasil tetap tampil walau penyimpanan riwayat gagal.
    }
  }

  List<Map<String, dynamic>> _rankingPayload(DecisionResult? result) {
    if (result == null) return const [];
    return result.ranking
        .map(
          (ranked) => <String, dynamic>{
            'rank': ranked.rank,
            'name': ranked.alternative.name,
            'score': ranked.compositeScore,
          },
        )
        .toList();
  }

  /// Compare original vs simulated ranking positions.
  /// Positive delta means the alternative improved (moved up).
  Map<String, int> _computeRankChanges(DecisionResult simulated) {
    final changes = <String, int>{};
    final originalRanks = {
      for (final r in _originalResult!.ranking) r.alternative.id: r.rank,
    };
    for (final r in simulated.ranking) {
      final altId = r.alternative.id;
      final origRank = originalRanks[altId];
      if (origRank != null) {
        // Smaller rank number = better position, so improvement = orig - new
        changes[altId] = origRank - r.rank;
      }
    }
    return changes;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
