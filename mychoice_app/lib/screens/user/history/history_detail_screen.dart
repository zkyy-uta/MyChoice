import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:mychoice_app/core/localization/app_strings.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/mobile_background.dart';
import 'package:mychoice_app/features/decision_history/domain/entities/decision_history.dart';
import 'package:mychoice_app/features/decision_history/domain/services/saved_decision_codec.dart';
import 'package:mychoice_app/features/decision_history/presentation/providers/decision_history_provider.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/entities/what_if_simulation_result.dart';
import '../decision/result_screen.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/repositories/what_if_usage_repository.dart';

class HistoryDecision {
  const HistoryDecision({
    required this.id,
    required this.category,
    required this.title,
    required this.score,
    required this.dateGroup,
    required this.date,
    required this.recordedAt,
    this.priorities = const {
      'Price': 30,
      'Performance': 35,
      'Battery': 20,
      'Storage': 15,
    },
    this.status = 'Decision Made',
    this.review = '',
    this.rating = 0,
  });

  final String id;
  final String category;
  final String title;
  final double score;
  final String dateGroup;
  final String date;
  final DateTime recordedAt;
  final Map<String, int> priorities;
  final String status;
  final String review;
  final int rating;

  IconData get icon => switch (category) {
    'Technology' => Icons.laptop_mac_rounded,
    'Education' || 'Internship' => Icons.school_rounded,
    'Fashion' => Icons.checkroom_rounded,
    _ => Icons.category_rounded,
  };
}

class HistoryDetailScreen extends StatefulWidget {
  const HistoryDetailScreen({
    required this.decision,
    this.decisionHistoryId,
    super.key,
  });

  final HistoryDecision decision;
  final String? decisionHistoryId;

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  late TextEditingController _reviewController;
  int _selectedRating = 0;
  bool _isSaving = false;
  bool _hasSavedReview = false;
  bool _openingResult = false;
  List<WhatIfSimulationResult> _whatIfResults = const [];

  @override
  void initState() {
    super.initState();
    _reviewController = TextEditingController(text: widget.decision.review);
    _selectedRating = widget.decision.rating;
    _hasSavedReview =
        widget.decision.rating > 0 || widget.decision.review.trim().isNotEmpty;
    _loadWhatIfResults();
  }

  /// Ambil hasil What-If yang tersimpan untuk keputusan ini. Bila server
  /// belum punya datanya (mis. migration belum dijalankan), bagian ini
  /// disembunyikan tanpa mengganggu halaman.
  Future<void> _loadWhatIfResults() async {
    final historyId = widget.decisionHistoryId ?? widget.decision.id;
    if (historyId.isEmpty) return;
    WhatIfUsageRepository? repository;
    try {
      repository = context.read<WhatIfUsageRepository>();
    } on ProviderNotFoundException {
      return;
    }

    try {
      final results = await repository.getResultsForDecision(historyId);
      if (!mounted || results.isEmpty) return;
      setState(() => _whatIfResults = results);
    } catch (_) {
      // Diamkan: detail history tetap bisa dibuka.
    }
  }

  /// Skor What-If disimpan dalam skala 0–100, sedangkan skor history dalam
  /// skala 0–1. Samakan tampilannya supaya mudah dibandingkan.
  String _whatIfScore(WhatIfSimulationResult result) {
    if (result.simulatedRanking.isEmpty) return '-';
    final score = result.simulatedRanking.first.score;
    return (score > 1.5 ? score / 100 : score).toStringAsFixed(2);
  }

  /// Buka kembali hasil keputusan asli yang tersimpan. Bila payload lengkap
  /// tersedia, semua alternatif, kriteria, bobot, peringkat, dan analisis
  /// dipulihkan tanpa menghitung ulang. Riwayat lama tanpa payload memakai
  /// data ringkas yang tersimpan di riwayat.
  Future<void> _openDecisionResult() async {
    if (_openingResult) return;
    setState(() => _openingResult = true);
    try {
      final historyId = widget.decisionHistoryId ?? widget.decision.id;
      DecisionHistory? detail;
      try {
        detail = await context
            .read<DecisionHistoryProvider>()
            .loadDetail(historyId);
      } catch (_) {
        detail = null;
      }
      if (!mounted) return;

      final saved = SavedDecisionCodec.decode(detail?.resultPayload);
      if (saved != null) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResultScreen(
              decisionKey: saved.decisionKey,
              category: saved.category,
              subcategory: saved.subcategory,
              choices: saved.result.ranking
                  .map(
                    (ranked) => RankedChoice(
                      name: ranked.alternative.name,
                      score: ranked.compositeScore / 100,
                    ),
                  )
                  .toList(),
              sawResult: saved.result,
              matrix: saved.matrix,
              criteriaMap: saved.criteriaMap,
              weights: saved.weights,
              excludedCriteria: saved.excludedCriteria,
              priorities: saved.priorities,
              fromHistory: true,
              restoredAnalysisNote: saved.analysisNote,
            ),
          ),
        );
        return;
      }

      final category = detail?.category ?? widget.decision.category;
      final subcategory = detail?.subcategory ?? widget.decision.title;
      final score = detail?.score ?? widget.decision.score;
      final priorities = detail?.priorities.isNotEmpty == true
          ? detail!.priorities
          : Map<String, dynamic>.from(
              widget.decision.priorities.map(
                (key, value) => MapEntry(key, value),
              ),
            );
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            category: category,
            subcategory: subcategory,
            choices: [
              RankedChoice(name: widget.decision.title, score: score),
            ],
            priorities: priorities,
            fromHistory: true,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingResult = false);
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _saveReviewAndRating() async {
    final historyId = widget.decisionHistoryId ?? widget.decision.id;
    if (historyId.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final provider = context.read<DecisionHistoryProvider>();
      final success = await provider.saveReviewAndRating(
        decisionHistoryId: historyId,
        rating: _selectedRating,
        review: _reviewController.text.trim().isEmpty
            ? null
            : _reviewController.text.trim(),
      );

      if (!mounted) return;
      if (success) {
        setState(() => _hasSavedReview = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review and rating saved.'),
            backgroundColor: AppColors.success80,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.error ?? 'Failed to save review.'),
            backgroundColor: AppColors.error80,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save review: $e'),
          backgroundColor: AppColors.error80,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text('Decision Detail', style: AppTypography.appBarTitle),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.lg,
                    AppSpacing.screenHorizontal,
                    120,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            widget.decision.icon,
                            color: AppColors.primaryDark,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            widget.decision.category,
                            style: AppTypography.oneLinerSemibold.copyWith(
                              color: AppColors.textPurple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(widget.decision.title, style: AppTypography.small),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          key: const Key('view-decision-result'),
                          onPressed: _openingResult
                              ? null
                              : _openDecisionResult,
                          icon: _openingResult
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.insights_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            _openingResult
                                ? 'Opening...'
                                : 'View Decision Result',
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _DetailSection(
                        title: 'Decision Date',
                        child: Text(
                          widget.decision.date,
                          style: AppTypography.small,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _DetailSection(
                        title: 'Final Score',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _whatIfResults.isEmpty
                                  ? 'Score: '
                                        '${widget.decision.score.toStringAsFixed(2)}'
                                  : 'Original score: '
                                        '${widget.decision.score.toStringAsFixed(2)}',
                              style: AppTypography.small,
                            ),
                            for (var i = 0; i < _whatIfResults.length; i++)
                              Text(
                                'What-If ${i + 1} score: '
                                '${_whatIfScore(_whatIfResults[i])}',
                                style: AppTypography.small,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _DetailSection(
                        title: 'Your Priorities',
                        child: Column(
                          children: widget.decision.priorities.entries.map((
                            entry,
                          ) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      entry.key,
                                      style: AppTypography.small,
                                    ),
                                  ),
                                  Text(
                                    '${entry.value}%',
                                    style: AppTypography.small,
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      if (_whatIfResults.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _DetailSection(
                          title:
                              'What-If Simulations (${_whatIfResults.length})',
                          child: Column(
                            children: [
                              for (var i = 0; i < _whatIfResults.length; i++)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _WhatIfSimulationCard(
                                    index: i + 1,
                                    simulation: _whatIfResults[i],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      _DetailSection(
                        title: 'Decision Status',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 15,
                                  color: AppColors.primary88,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  widget.decision.status,
                                  style: AppTypography.small,
                                ),
                              ],
                            ),
                            if (_whatIfResults.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.tune_rounded,
                                      size: 15,
                                      color: AppColors.primary88,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      'What-If simulation used '
                                      '${_whatIfResults.length}x',
                                      style: AppTypography.small,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(color: AppColors.grey400),
                      const SizedBox(height: AppSpacing.md),
                      _DetailSection(
                        title: 'Your Review',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.shadowLight,
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: List.generate(5, (index) {
                                      final isSelected = index < _selectedRating;
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 2),
                                        child: IconButton(
                                          padding: const EdgeInsets.all(4),
                                          constraints: const BoxConstraints(
                                            minWidth: 36,
                                            minHeight: 36,
                                          ),
                                          tooltip: 'Rate ${index + 1} star',
                                          icon: Icon(
                                            Icons.star_rounded,
                                            size: 30,
                                            color: isSelected
                                                ? const Color(0xFFC27A00)
                                                : AppColors.grey400,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _selectedRating = index + 1;
                                            });
                                          },
                                        ),
                                      );
                                    }),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    _selectedRating == 0
                                        ? 'No rating yet'
                                        : 'Rating: $_selectedRating stars',
                                    style: AppTypography.small.copyWith(
                                      color: _selectedRating == 0
                                          ? AppColors.textSecondary
                                          : const Color(0xFF8A5700),
                                      fontWeight: _selectedRating == 0
                                          ? FontWeight.w400
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            TextField(
                              controller: _reviewController,
                              maxLines: 3,
                              style: AppTypography.small.copyWith(
                                color: AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: context.tr('Write your review here...'),
                                hintStyle: AppTypography.small.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.inputRadius,
                                  ),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.inputRadius,
                                  ),
                                  borderSide: const BorderSide(
                                    color: AppColors.primary88,
                                    width: 1.4,
                                  ),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.md,
                                ),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: FilledButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : _saveReviewAndRating,
                                icon: _isSaving
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(
                                        _hasSavedReview
                                            ? Icons.edit_outlined
                                            : Icons.save_rounded,
                                        size: 18,
                                      ),
                                label: Text(
                                  _isSaving
                                      ? 'Saving...'
                                      : _hasSavedReview
                                      ? 'Edit Review'
                                      : 'Save Review & Rating',
                                ),
                              ),
                            ),
                          ],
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
    );
  }
}

/// Kartu satu hasil What-If: prioritas asli, prioritas yang dicoba user,
/// dan peringkat baru hasil simulasi.
class _WhatIfSimulationCard extends StatelessWidget {
  const _WhatIfSimulationCard({
    required this.index,
    required this.simulation,
  });

  final int index;
  final WhatIfSimulationResult simulation;

  static String _criterionLabel(String id) {
    if (id.isEmpty) return id;
    return id[0].toUpperCase() + id.substring(1);
  }

  String _weightsText(Map<String, double> weights) {
    if (weights.isEmpty) return '-';
    return weights.entries
        .map(
          (entry) =>
              '${_criterionLabel(entry.key)} ${entry.value.toStringAsFixed(0)}%',
        )
        .join(' · ');
  }

  /// Skor What-If tersimpan dalam skala 0–100.
  String _normalizedScore(double score) {
    return (score > 1.5 ? score / 100 : score).toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final simulated = simulation.simulatedRanking;
    final top = simulated.isEmpty ? null : simulated.first;
    final createdAt = simulation.createdAt;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.primary20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Simulation $index · ${createdAt.day} ${createdAt.month} '
            '${createdAt.year}',
            style: AppTypography.smallSemibold.copyWith(
              color: AppColors.textPurple,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Original: ${_weightsText(simulation.originalWeights)}',
            style: AppTypography.small.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            'Your What-If: ${_weightsText(simulation.simulatedWeights)}',
            style: AppTypography.small.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          if (top != null)
            Text(
              'New result: #1 ${top.name} '
              '(${_normalizedScore(top.score)})',
              style: AppTypography.small.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          for (final entry in simulated.skip(1))
            Text(
              '#${entry.rank} ${entry.name} '
              '(${_normalizedScore(entry.score)})',
              style: AppTypography.small.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.oneLinerSemibold.copyWith(
            color: AppColors.textPurple,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        child,
      ],
    );
  }
}
