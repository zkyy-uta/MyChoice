import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/app_language.dart';
import 'package:mychoice_app/core/localization/app_strings.dart';
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/decision_key.dart';
import '../../../core/widgets/basic_daily_decision_limit_dialog.dart';
import '../../../core/widgets/mobile_background.dart';
import '../../../features/decision_history/domain/services/saved_decision_codec.dart';
import '../../../features/guided_tour/guided_tour_controller.dart';
import '../../../features/guided_tour/guided_tour_target.dart';
import 'package:mychoice_app/features/decision_history/domain/entities/decision_history.dart';
import 'package:mychoice_app/features/decision_history/presentation/providers/decision_history_provider.dart';
import 'package:mychoice_app/features/keputusan/presentation/providers/keputusan_provider.dart';
import '../comparison/mf08_manual_choice_structuring_screen.dart';
import '../history/history_detail_screen.dart';
import '../history/history_sample_data.dart';
import 'detail_analysis_screen.dart';
import 'package:mychoice_app/features/what_if_simulation/presentation/providers/simulation_provider.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/calculation_breakdown.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/saw_configuration.dart';
import 'package:mychoice_app/features/decision_engine/data/services/decision_explanation_service.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_explanation.dart';
import 'package:mychoice_app/features/decision_engine/domain/repositories/decision_explanation_template_repository.dart';

/// A single score returned by the SAW decision engine.
/// The UI only displays values; scoring must happen in the backend.
class RankedChoice {
  const RankedChoice({required this.name, required this.score});

  final String name;
  final double score;
}

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    this.category = 'Technology',
    this.subcategory = 'Laptop',
    this.choices = const [
      RankedChoice(name: 'Lenovo IdeaPad Slim 5', score: 0.86),
      RankedChoice(name: 'ASUS Vivobook 14', score: 0.79),
      RankedChoice(name: 'Acer Aspire 5', score: 0.74),
    ],
    this.priorities = const {},
    this.decisionKey,
    this.sawResult,
    this.matrix,
    this.criteriaMap,
    this.weights,
    this.excludedCriteria = const [],
    this.explanationService,
    this.onComparison,
    this.onAnalysis,
    this.onWhatIf,
    this.onSave,
    this.onTabSelected,
    this.fromHistory = false,
    this.isTourDemo = false,
    this.restoredAnalysisNote,
  });

  final String category;
  final String subcategory;
  final List<RankedChoice> choices;

  /// Priorities dari criteria yang dipilih user, e.g. {"Price": 30.0, "RAM": 40.0}
  final Map<String, dynamic> priorities;

  /// Kunci kuota What-If untuk keputusan ini. Layar pemanggil wajib memberi
  /// kunci yang sama setiap kali layar hasil dibuka ulang.
  final String? decisionKey;

  /// Hasil SAW asli. Bila diisi, daftar [choices] dan skor di layar ini
  /// mengikuti hasil perhitungan, bukan angka tampilan lama.
  final DecisionResult? sawResult;
  final DecisionMatrix? matrix;
  final Map<String, Criterion>? criteriaMap;
  final Map<String, double>? weights;
  final List<String> excludedCriteria;

  /// Service opsional untuk test. Bila null, layar memakai repository dari
  /// provider dan konfigurasi AI build ini.
  final DecisionExplanationService? explanationService;

  final VoidCallback? onComparison;
  final VoidCallback? onAnalysis;
  final VoidCallback? onWhatIf;
  final Future<void> Function()? onSave;

  /// 0: Home, 1: Decision, 2: Insight, 3: History, 4: Profile.
  final ValueChanged<int>? onTabSelected;

  /// True when the result is reopened from History. In this mode the saved
  /// result is shown as-is and the screen never saves a duplicate record.
  final bool fromHistory;

  /// True when this result comes from the demo decision inside the onboarding
  /// guide tour. Demo results are never saved, so they do not use the daily
  /// decision quota and never appear in History or statistics.
  final bool isTourDemo;

  /// Original analysis text saved with the decision, when available.
  final String? restoredAnalysisNote;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  static const purple = AppColors.primary88;
  static const darkPurple = AppColors.textPurple;
  bool saving = false;
  bool saved = false;
  bool _allowPop = false;
  bool _exitDialogOpen = false;
  final ValueNotifier<DecisionExplanationState> _explanationState =
      ValueNotifier(const DecisionExplanationState());
  AppLanguage? _explanationLanguage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Penjelasan disiapkan otomatis setelah hasil SAW tampil. Tidak ada tombol
    // generate. Template database dicek lebih dulu supaya token AI tidak
    // terpakai bila set prioritas sudah punya teks tersimpan. Penjelasan
    // disiapkan ulang saat bahasa aplikasi berubah.
    final language = AppLanguageScope.of(context);
    final restoredNote = widget.restoredAnalysisNote?.trim();
    if (widget.fromHistory && restoredNote != null && restoredNote.isNotEmpty) {
      _explanationState.value = DecisionExplanationState(
        explanation: DecisionExplanation(
          text: restoredNote,
          source: DecisionExplanationSource.prepared,
        ),
      );
    } else if (_hasSawData && language != _explanationLanguage) {
      _explanationLanguage = language;
      if (_explanationState.value.explanation == null) {
        _explanationState.value = const DecisionExplanationState(loading: true);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_prepareExplanation(language));
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        context.read<GuidedTourController>().onAction(
          GuidedTourController.actionResultOpened,
        );
      } catch (_) {
        // Tour is optional in isolated screens and tests.
      }
    });
  }

  /// Prioritas pengguna (nama kriteria → bobot 0-100). Dipakai untuk signature
  /// template, supaya template tetap cocok walau ada kriteria tanpa angka.
  Map<String, double> get _priorityWeights {
    final result = <String, double>{};
    widget.priorities.forEach((key, value) {
      if (value is num) result[key] = value.toDouble();
    });
    return result;
  }

  Future<void> _prepareExplanation(AppLanguage language) async {
    final result = widget.sawResult;
    final matrix = widget.matrix;
    final criteriaMap = widget.criteriaMap;
    final weights = widget.weights;
    if (result == null ||
        matrix == null ||
        criteriaMap == null ||
        weights == null) {
      return;
    }

    DecisionExplanationTemplateRepository? templateRepository;
    try {
      templateRepository = context
          .read<DecisionExplanationTemplateRepository>();
    } catch (_) {
      templateRepository = null;
    }

    final service =
        widget.explanationService ??
        DecisionExplanationService(templateRepository: templateRepository);
    try {
      final explanation = await service.prepare(
        result: result,
        matrix: matrix,
        criteriaMap: criteriaMap,
        weights: weights,
        category: widget.category,
        subcategory: widget.subcategory,
        excludedCriteria: widget.excludedCriteria,
        priorities: _priorityWeights,
        indonesian: language == AppLanguage.indonesian,
      );
      if (!mounted) return;
      _explanationState.value = DecisionExplanationState(
        explanation: explanation,
      );
    } catch (_) {
      if (!mounted) return;
      _explanationState.value = const DecisionExplanationState();
    }
  }

  @override
  void dispose() {
    _explanationState.dispose();
    super.dispose();
  }

  /// Kunci kuota keputusan ini. Kuota What-If dihitung per kunci, bukan per
  /// daftar alternatif. Nilai dari [ResultScreen.decisionKey] dipakai ulang
  /// supaya membuka ulang layar tidak memberi kuota baru.
  late final String _decisionKey = widget.decisionKey ?? newDecisionKey();

  // ignore: unused_element
  void _unavailable(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature screen is not connected yet.')),
    );
  }

  void _showTourDemoMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'This is a demo decision from the guide tour. It is not saved to '
          'History, so your daily decision quota stays available.',
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (saving || saved) return;
    if (widget.isTourDemo) {
      _showTourDemoMessage();
      return;
    }

    final navigator = Navigator.of(context);
    final created = await _persistDecision();
    if (!mounted || created == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Decision saved successfully! View it in History.'),
        backgroundColor: AppColors.success80,
      ),
    );
    // Langsung navigate ke History dan reload datanya
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    navigator.pushNamedAndRemoveUntil(
      '/history',
      (route) => route.settings.name == '/dashboard',
    );
  }

  /// Tombol panah kembali dan tombol back HP menanyakan konfirmasi lebih
  /// dulu. Bila user memilih Yes, keputusan disimpan ke history lalu layar
  /// ditutup. Bila memilih Cancel, user tetap di layar hasil.
  Future<void> _handleBack() async {
    if (saving || _exitDialogOpen) return;
    _exitDialogOpen = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('Are you sure you want to exit?')),
        content: Text(
          dialogContext.tr('Your decision will be saved to History.'),
        ),
        actions: [
          TextButton(
            key: const Key('result-exit-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.tr('Cancel')),
          ),
          FilledButton(
            key: const Key('result-exit-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.tr('Yes')),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;
    if (confirmed != true || !mounted) return;

    final navigator = Navigator.of(context);
    if (widget.fromHistory || widget.isTourDemo) {
      navigator.pop();
      return;
    }

    if (!saved) {
      final created = await _persistDecision();
      if (!mounted) return;
      // Dialog batas harian bisa memindahkan user ke Premium atau Dashboard.
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
      // Simpan gagal: tetap di layar hasil supaya user bisa mencoba lagi.
      if (created == null) return;
    }

    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) navigator.pop();
    });
  }

  /// Simpan keputusan ke history, tabel keputusan, dan tautkan hasil What-If.
  /// Mengembalikan null bila penyimpanan gagal atau dibatasi paket.
  Future<DecisionHistory?> _persistDecision() async {
    // Baca provider sebelum await supaya BuildContext tidak dipakai setelah
    // jeda async.
    SimulationProvider? simulationProvider;
    try {
      simulationProvider = context.read<SimulationProvider>();
    } on ProviderNotFoundException {
      simulationProvider = null;
    }

    setState(() => saving = true);
    try {
      final historyProvider = context.read<DecisionHistoryProvider>();

      final sorted = [..._baseChoices]
        ..sort((a, b) => b.score.compareTo(a.score));
      final top = sorted.isEmpty ? null : sorted.first;

      // Simpan hasil asli agar bisa dibuka lagi dari History tanpa hitung ulang.
      Map<String, dynamic>? resultPayload;
      if (_hasSawData) {
        resultPayload = SavedDecisionCodec.encode(
          SavedDecisionData(
            category: widget.category,
            subcategory: widget.subcategory,
            priorities: widget.priorities,
            result: widget.sawResult!,
            matrix: widget.matrix!,
            criteriaMap: widget.criteriaMap!,
            weights: widget.weights!,
            excludedCriteria: widget.excludedCriteria,
            decisionKey: _decisionKey,
            analysisNote: _explanationState.value.explanation?.text,
          ),
        );
      }

      // 1. Simpan ke decision_histories (untuk history screen)
      final created = await historyProvider.addHistory(
        category: widget.category,
        subcategory: widget.subcategory,
        title: top?.name ?? widget.subcategory,
        score: top?.score ?? 0.85,
        finalOption: top?.name,
        decisionDate: DateTime.now(),
        priorities: widget.priorities,
        resultPayload: resultPayload,
      );
      if (!mounted) return null;
      if (created == null) {
        final error = historyProvider.error ?? 'Unknown save error.';
        if (historyProvider.errorCode == 'BASIC_DAILY_DECISION_LIMIT') {
          final action = await showBasicDailyDecisionLimitDialog(context);
          if (!mounted) return null;
          handleBasicDailyDecisionLimitAction(context, action);
          return null;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save decision: $error')),
        );
        return null;
      }

      // Tautkan hasil What-If keputusan ini ke riwayat yang baru disimpan.
      if (simulationProvider != null &&
          simulationProvider.decisionKey == _decisionKey) {
        await simulationProvider.linkToDecision(created.id);
      }

      // 2. Simpan ke tabel keputusan (ERD) — tidak block jika gagal
      if (mounted) {
        try {
          final keputusanProvider = context.read<KeputusanProvider>();
          await keputusanProvider.addKeputusan(
            namaKategori: widget.category,
            namaSubkategori: widget.subcategory,
            judul: top?.name ?? widget.subcategory,
            status: 'selesai',
            decisionHistoryId: created.id,
          );
        } catch (_) {
          // Riwayat utama sudah tersimpan, jadi kegagalan ini tidak dibatalkan.
        }
      }

      historySampleDecisions.insert(
        0,
        HistoryDecision(
          id: created.id,
          category: created.category,
          title: created.title,
          score: created.score,
          dateGroup: 'Today',
          date: 'Today',
          recordedAt: created.createdAt,
          status: 'Decision Made',
        ),
      );

      if (mounted) setState(() => saved = true);
      return created;
    } catch (error) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save decision: $error')),
      );
      return null;
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  bool get _hasSawData =>
      widget.sawResult != null &&
      widget.matrix != null &&
      widget.criteriaMap != null &&
      widget.weights != null;

  /// Daftar pilihan yang ditampilkan. Hasil SAW selalu menang atas angka
  /// tampilan yang dikirim pemanggil lama.
  List<RankedChoice> get _baseChoices {
    final result = widget.sawResult;
    if (result == null || result.ranking.isEmpty) return widget.choices;
    return result.ranking
        .map(
          (ranked) => RankedChoice(
            name: ranked.alternative.name,
            score: ranked.compositeScore / 100,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    // Layar ini mendengarkan SimulationProvider supaya ranking What-If yang
    // baru dipakai langsung tampil saat layar What-If ditutup.
    SimulationProvider? simulation;
    try {
      simulation = context.watch<SimulationProvider>();
    } on ProviderNotFoundException {
      simulation = null;
    }
    final simulated =
        (simulation != null && simulation.decisionKey == _decisionKey)
        ? simulation.simulatedResult
        : null;

    final List<RankedChoice> sorted;
    final int? whatIfNumber;
    if (simulated == null || simulated.ranking.isEmpty) {
      sorted = [..._baseChoices]..sort((a, b) => b.score.compareTo(a.score));
      whatIfNumber = null;
    } else {
      // compositeScore disimpan 0–100, skor layar ini 0–1.
      sorted = simulated.ranking
          .map(
            (ranked) => RankedChoice(
              name: ranked.alternative.name,
              score: ranked.compositeScore > 1.5
                  ? ranked.compositeScore / 100
                  : ranked.compositeScore,
            ),
          )
          .toList();
      whatIfNumber = simulation!.simulationCount;
    }
    final top = sorted.isEmpty ? null : sorted.first;
    final sawScale = widget.sawResult != null || simulated != null;
    String scoreText(double score) =>
        (sawScale ? score * 100 : score).toStringAsFixed(2);

    return PopScope(
      canPop: _allowPop || widget.fromHistory || saved || widget.isTourDemo,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_handleBack());
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: MobileBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 19,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 42,
                        child: IconButton(
                          tooltip: 'Back',
                          onPressed: () => unawaited(_handleBack()),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 19,
                            color: darkPurple,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Decision Results',
                          textAlign: TextAlign.center,
                          style: AppTypography.sectionInnerTitle.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 19,
                            color: darkPurple,
                          ),
                        ),
                      ),
                      const SizedBox(width: 42),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 115),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🎯 Your Decision Results',
                          style: AppTypography.small.copyWith(
                            color: AppColors.grey600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Based on the criteria and priorities you selected',
                          style: AppTypography.extraSmallSemibold.copyWith(
                            fontWeight: FontWeight.w400,
                            fontSize: 11,
                            color: AppColors.grey600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: AppColors.grey300, thickness: 0.8),
                        const SizedBox(height: 8),
                        Text(
                          'Category',
                          style: AppTypography.sectionInnerTitle.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: darkPurple,
                          ),
                        ),
                        const SizedBox(height: 11),
                        Row(
                          children: [
                            const Icon(
                              Icons.laptop_mac_rounded,
                              size: 22,
                              color: purple,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                widget.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.small.copyWith(
                                  color: darkPurple,
                                ),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                                color: purple,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                widget.subcategory,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.small.copyWith(
                                  color: darkPurple,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 26),
                        if (whatIfNumber != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary20,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.primary40),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '🔁 What-If $whatIfNumber Result',
                                  style: AppTypography.smallSemibold.copyWith(
                                    color: darkPurple,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'This ranking uses the priorities you set in '
                                  'What-If $whatIfNumber. Your saved decision '
                                  'still uses the original priorities.',
                                  style: AppTypography.extraSmallSemibold
                                      .copyWith(
                                        fontWeight: FontWeight.w400,
                                        fontSize: 11,
                                        color: AppColors.grey600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (top != null) ...[
                          GuidedTourTarget(
                            id: GuidedTourKeys.resultRanking,
                            child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x26777078),
                                  blurRadius: 5,
                                  offset: Offset(3, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '🥇 ${top.name}',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.oneLinerSemibold
                                      .copyWith(
                                        color: darkPurple,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Final Score',
                                  style: AppTypography.small.copyWith(
                                    color: purple,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  scoreText(top.score),
                                  style: AppTypography.sectionTitle.copyWith(
                                    color: darkPurple,
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '⭐ Top Recommendation',
                                  style: AppTypography.small.copyWith(
                                    color: purple,
                                  ),
                                ),
                              ],
                            ),
                            ),
                          ),
                          const SizedBox(height: 30),
                          Text(
                            'Top Picks Ranking',
                            style: AppTypography.sectionInnerTitle.copyWith(
                              color: darkPurple,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...sorted.asMap().entries.map((entry) {
                            final index = entry.key;
                            final choice = entry.value;
                            const medals = ['🥇', '🥈', '🥉'];

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Text(
                                    index < medals.length
                                        ? medals[index]
                                        : '${index + 1}.',
                                    style: AppTypography.small.copyWith(
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      choice.name,
                                      style: AppTypography.small.copyWith(
                                        fontSize: 13,
                                        color: darkPurple,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    scoreText(choice.score),
                                    style: AppTypography.small.copyWith(
                                      fontSize: 13,
                                      color: darkPurple,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ] else ...[
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Text(
                                'No ranking results available.',
                                style: AppTypography.body,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        const Divider(color: AppColors.grey400),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: _glassButton(
                            icon: Icons.compare_arrows_rounded,
                            label: 'View Comparison',
                            subtitle:
                                'Compare the data and scores for each option',
                            onPressed: () => _openComparison(context),
                            wide: true,
                          ),
                        ),
                        const SizedBox(height: 17),
                        GuidedTourTarget(
                          id: GuidedTourKeys.resultActions,
                          child: Row(
                          children: [
                            Expanded(
                              child: _glassButton(
                                icon: Icons.lightbulb_outline_rounded,
                                label: 'Analysis Details',
                                subtitle: 'Why these results?',
                                onPressed: () => _openAnalysis(context),
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: _glassButton(
                                icon: Icons.autorenew_rounded,
                                label: 'What-If',
                                subtitle: 'Try another scenario',
                                onPressed: () {
                                  // Inisialisasi SimulationProvider dengan data keputusan asli
                                  final simProvider = context
                                      .read<SimulationProvider>();

                                  // Hasil SAW asli: What-If memakai matriks dan
                                  // bobot yang sama dengan keputusan ini.
                                  if (_hasSawData) {
                                    simProvider.initialize(
                                      originalResult: widget.sawResult!,
                                      matrix: widget.matrix!,
                                      criteriaMap: widget.criteriaMap!,
                                      originalWeights: widget.weights!,
                                      category: widget.category,
                                      subcategory: widget.subcategory,
                                      decisionKey: _decisionKey,
                                    );
                                    Navigator.of(context).pushNamed('/what-if');
                                    return;
                                  }

                                  // Buat mock Alternative dari choices
                                  final alternatives = widget.choices
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                        final index = entry.key;
                                        final choice = entry.value;
                                        return Alternative(
                                          id: 'alt_$index',
                                          name: choice.name,
                                          source: 'custom',
                                        );
                                      })
                                      .toList();

                                  // Definisikan kriteria
                                  final criteria = [
                                    Criterion(
                                      id: 'price',
                                      name: 'Price',
                                      type: CriterionType.cost,
                                      source: 'suggested',
                                    ),
                                    Criterion(
                                      id: 'performance',
                                      name: 'Performance',
                                      type: CriterionType.benefit,
                                      source: 'suggested',
                                    ),
                                    Criterion(
                                      id: 'battery',
                                      name: 'Battery',
                                      type: CriterionType.benefit,
                                      source: 'suggested',
                                    ),
                                    Criterion(
                                      id: 'storage',
                                      name: 'Storage',
                                      type: CriterionType.benefit,
                                      source: 'suggested',
                                    ),
                                  ];

                                  final criteriaMap = {
                                    for (final c in criteria) c.id: c,
                                  };

                                  // Buat matrix dengan nilai mentah
                                  final values =
                                      <String, Map<String, double>>{};
                                  for (final alt in alternatives) {
                                    final idx = alternatives.indexOf(alt);
                                    values[alt.id] = {
                                      'price': 70.0 + (idx * 5.0),
                                      'performance': 75.0 + (idx * 4.0),
                                      'battery': 65.0 + (idx * 6.0),
                                      'storage': 80.0 + (idx * 3.0),
                                    };
                                  }

                                  final matrix = DecisionMatrix(
                                    alternatives: alternatives,
                                    criteria: criteria,
                                    values: values,
                                  );

                                  // Bobot asli (dari create decision)
                                  final originalWeights = <String, double>{
                                    'price': 30.0,
                                    'performance': 35.0,
                                    'battery': 20.0,
                                    'storage': 15.0,
                                  };

                                  // Buat breakdown per alternative
                                  final breakdown =
                                      <String, CalculationBreakdown>{};
                                  for (
                                    int i = 0;
                                    i < alternatives.length;
                                    i++
                                  ) {
                                    final alt = alternatives[i];
                                    final choice = widget.choices[i];
                                    final critBreakdown =
                                        <String, NormalizedScore>{};
                                    for (final crit in criteria) {
                                      final rawValue =
                                          values[alt.id]![crit.id]!;
                                      final normalized = rawValue / 100.0;
                                      final weight =
                                          (originalWeights[crit.id] ?? 0) /
                                          100.0;
                                      critBreakdown[crit.id] = NormalizedScore(
                                        normalized: normalized,
                                        weight: weight,
                                        weighted: normalized * weight,
                                      );
                                    }
                                    breakdown[alt.id] = CalculationBreakdown(
                                      alternativeId: alt.id,
                                      criteria: critBreakdown,
                                      compositeScore: choice.score * 100,
                                    );
                                  }

                                  // Buat ranking
                                  final ranking = widget.choices
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                        final index = entry.key;
                                        final choice = entry.value;
                                        return RankedAlternative(
                                          rank: index + 1,
                                          alternative: alternatives[index],
                                          compositeScore: choice.score * 100,
                                        );
                                      })
                                      .toList();

                                  final originalResult = DecisionResult(
                                    ranking: ranking,
                                    breakdown: breakdown,
                                    algorithmVersion: '1.0',
                                    calculatedAt: DateTime.now(),
                                    config: SAWConfiguration.defaultConfig(),
                                  );

                                  simProvider.initialize(
                                    originalResult: originalResult,
                                    matrix: matrix,
                                    criteriaMap: criteriaMap,
                                    originalWeights: originalWeights,
                                    category: widget.category,
                                    subcategory: widget.subcategory,
                                    decisionKey: _decisionKey,
                                  );

                                  Navigator.of(context).pushNamed('/what-if');
                                },
                              ),
                            ),
                          ],
                          ),
                        ),
                        const SizedBox(height: 33),
                        Center(
                          child: SizedBox(
                            width: 205,
                            height: 43,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary88,
                                disabledBackgroundColor: AppColors.primary88
                                    .withValues(alpha: 0.55),
                                shape: const StadiumBorder(),
                              ),
                              onPressed:
                                  (saving || saved || top == null ||
                                      widget.fromHistory)
                                  ? null
                                  : _save,
                              icon: saving
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      saved
                                          ? Icons.done_all_rounded
                                          : Icons.check_rounded,
                                      size: 18,
                                    ),
                              label: Text(
                                (saved || widget.fromHistory)
                                    ? 'Decision Saved'
                                    : 'Save Decision',
                                style: AppTypography.buttonMedium,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // bottomNavigationBar: _navigation(),
      ),
    );
  }

  void _openComparison(BuildContext context) {
    if (widget.onComparison != null) {
      widget.onComparison!();
      return;
    }
    Navigator.of(context).pushNamed(
      '/mf08-comparison',
      arguments: Mf08ComparisonArguments(
        category: widget.category,
        subcategory: widget.subcategory,
        choices: _comparisonChoices,
      ),
    );
  }

  /// Isi tabel comparison. Bila hasil SAW ada, nilai mentah, kontribusi, dan
  /// bobot diambil dari perhitungan SAW. Tanpa hasil SAW, skor tampilan lama
  /// dipakai seperti sebelumnya.
  List<ComparisonChoice> get _comparisonChoices {
    final result = widget.sawResult;
    final matrix = widget.matrix;
    final criteriaMap = widget.criteriaMap;
    if (result == null || matrix == null || criteriaMap == null) {
      return _baseChoices
          .map(
            (choice) =>
                ComparisonChoice(name: choice.name, finalScore: choice.score),
          )
          .toList();
    }

    return result.ranking.map((ranked) {
      final breakdown = result.getBreakdownForAlternative(
        ranked.alternative.id,
      );
      final contributions = <String, double>{};
      final criterionWeights = <String, double>{};
      if (breakdown != null) {
        for (final entry in breakdown.criteria.entries) {
          final name = criteriaMap[entry.key]?.name ?? entry.key;
          contributions[name] = entry.value.weighted;
          criterionWeights[name] = entry.value.weight * 100;
        }
      }
      final values = <String, double>{};
      for (final criterion in matrix.criteria) {
        final raw = matrix.getValue(ranked.alternative.id, criterion.id);
        if (raw != null) values[criterion.name] = raw;
      }
      return ComparisonChoice(
        name: ranked.alternative.name,
        finalScore: ranked.compositeScore,
        criteriaValues: values,
        criteriaContributions: contributions,
        criteriaWeights: criterionWeights,
      );
    }).toList();
  }

  void _openAnalysis(BuildContext context) {
    if (widget.onAnalysis != null) {
      widget.onAnalysis!();
      return;
    }
    final saw = widget.sawResult;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailAnalysisScreen(
          category: widget.category,
          subcategory: widget.subcategory,
          choices: _baseChoices,
          sawResult: saw,
          matrix: widget.matrix,
          criteriaMap: widget.criteriaMap,
          weights: widget.weights,
          excludedCriteria: widget.excludedCriteria,
          explanationListenable: _explanationState,
          onComparison: () => _openComparison(context),
        ),
      ),
    );
  }

  Widget _glassButton({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback? onPressed,
    bool wide = false,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.78),
      elevation: 2,
      shadowColor: AppColors.shadow,
      borderRadius: BorderRadius.circular(50),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(50),
        child: Container(
          constraints: BoxConstraints(minHeight: wide ? 55 : 58),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: purple),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTypography.smallSemibold.copyWith(
                        color: darkPurple,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppTypography.small.copyWith(
                  fontSize: 10.5,
                  color: purple,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
