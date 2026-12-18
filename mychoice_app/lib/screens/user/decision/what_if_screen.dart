import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:mychoice_app/features/what_if_simulation/presentation/providers/simulation_provider.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_spacing.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';

/// What-If Simulation screen – lets the user adjust criterion weights and see
/// how the ranking changes without permanently altering the decision.
class WhatIfScreen extends StatefulWidget {
  const WhatIfScreen({super.key});

  @override
  State<WhatIfScreen> createState() => _WhatIfScreenState();
}

class _WhatIfScreenState extends State<WhatIfScreen> {
  /// True setelah user memakai satu jatah What-If. Hasil simulasi dibiarkan
  /// hidup supaya layar Decision Results bisa menampilkannya.
  bool _committed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<SimulationProvider>();
      if (provider.originalResult != null) {
        unawaited(provider.refreshQuota());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MobileBackground(
        child: SafeArea(
          child: Consumer<SimulationProvider>(
            builder: (context, provider, _) {
              if (provider.originalResult == null) {
                return const Center(child: Text('No decision data available.'));
              }

              final original = provider.originalResult!;
              final weights = provider.simulatedWeights;
              final totalWeight = provider.totalSimulatedWeight;
              final weightOk = (totalWeight - 100.0).abs() < 0.5;

              return PopScope(
                // Hasil simulasi dibuang saat layar ini ditutup, sehingga
                // layar keputusan selalu menampilkan hasil asli, bukan hasil
                // prioritas What-If yang terakhir dijalankan.
                onPopInvokedWithResult: (didPop, _) {
                  if (didPop && !_committed) provider.clearSimulationOutput();
                },
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.md,
                        0,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              if (!_committed) provider.clearSimulationOutput();
                              Navigator.of(context).pop();
                            },
                            icon: const Icon(
                              Icons.arrow_back,
                              color: AppColors.textPurple,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'What-If Simulation',
                              style: AppTypography.sectionTitle.copyWith(
                                color: AppColors.textPurple,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'What if your priorities changed?',
                              style: AppTypography.body.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxl),

                            // ── Original Priorities ────────────────────────────────
                            _buildOriginalPriorities(provider),
                            const SizedBox(height: AppSpacing.xxl),

                            // ── Simulation Priorities ──────────────────────────────
                            _buildSectionTitle('Simulation Priorities'),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Enter a percentage for each criterion. The '
                              'total must equal 100%.',
                              style: AppTypography.small.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: provider.autoBalance,
                                icon: const Icon(Icons.balance, size: 16),
                                label: const Text('Split evenly'),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ...weights.entries.map((entry) {
                              final critId = entry.key;
                              final value = entry.value;

                              final displayName = _getDisplayName(critId);

                              return _WeightInputRow(
                                critId: critId,
                                displayName: displayName,
                                value: value,
                                onChanged: (v) =>
                                    provider.adjustWeight(critId, v),
                              );
                            }),
                            const SizedBox(height: AppSpacing.md),

                            // ── Total weight indicator ─────────────────────────────
                            _TotalWeightIndicator(
                              total: totalWeight,
                              isValid: weightOk,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (provider.quota != null)
                              Text(
                                '${_planLabel(provider.quota!.plan)} · '
                                '${provider.quota!.remaining} of '
                                '${provider.quota!.limit} What-If simulations '
                                'left for this decision.',
                                style: AppTypography.small.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            const SizedBox(height: AppSpacing.lg),

                            // ── Run Simulation button ──────────────────────────────
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: weightOk && !provider.isCalculating
                                    ? () => unawaited(
                                        _runSimulation(provider, original),
                                      )
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: weightOk
                                      ? AppColors.primaryDark
                                      : AppColors.primary40,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.buttonRadius,
                                    ),
                                  ),
                                ),
                                child: provider.isCalculating
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        'Run Simulation',
                                        style: AppTypography.buttonLarge,
                                      ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.sectionTitle.copyWith(color: AppColors.textPurple),
    );
  }

  Widget _buildOriginalPriorities(SimulationProvider provider) {
    final originalWeights = provider.originalWeights;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: AppColors.primary20,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.info_outline,
                color: AppColors.primary88,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Original Priorities',
              style: AppTypography.sectionInnerTitle.copyWith(
                color: AppColors.textPurple,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ...originalWeights.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _getDisplayName(entry.key),
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${entry.value.toInt()}%',
                  style: AppTypography.body.copyWith(
                    color: AppColors.primary88,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  String _planLabel(String plan) {
    switch (plan.toLowerCase()) {
      case 'premium':
        return 'Premium';
      case 'admin':
        return 'Admin';
      default:
        return 'Basic';
    }
  }

  String _getDisplayName(String critId) {
    switch (critId.toLowerCase()) {
      case 'price':
      case 'harga':
        return 'Price';
      case 'performance':
      case 'performa':
        return 'Performance';
      case 'battery':
      case 'battery life':
      case 'baterai':
        return 'Battery';
      case 'storage':
      case 'penyimpanan':
        return 'Storage';
      case 'weight':
      case 'berat':
        return 'Weight';
      default:
        return critId;
    }
  }

  /// Tiap What-If harus memakai prioritas yang berbeda dari sebelumnya.
  /// Kembalikan false bila user mengulang prioritas yang sama, supaya jatah
  /// What-If tidak terpakai untuk hasil yang sama.
  Future<bool> _ensureNewPriorities(SimulationProvider provider) async {
    if (!provider.usesSamePrioritiesAsPrevious()) return true;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Same priorities as before'),
        content: const Text(
          'Change at least one priority before you run another What-If. '
          'Each What-If must use different priorities. This run was not '
          'counted against your What-If quota.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    return false;
  }

  void _showQuotaReachedDialog(
    BuildContext context,
    SimulationProvider provider,
  ) {
    final quota = provider.quota;
    // Basic (limit 1x) baru boleh diarahkan ke upgrade. Premium hanya
    // diberi tahu bahwa kuota per keputusan sudah habis.
    final isPremiumTier = quota?.isPremium ?? false;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('What-If limit reached'),
        content: Text(
          quota == null
              ? 'You have used all What-If simulations allowed by your plan '
                    'for this decision.'
              : isPremiumTier
              ? 'You have used all ${quota.limit} What-If simulations for this '
                    'decision. The limit is counted per decision, so you can '
                    'simulate again when you start a new decision.'
              : 'Your plan allows ${quota.limit} What-If simulation for this '
                    'decision, and you have used ${quota.used}. Upgrade to '
                    'Premium to get 3 simulations per decision.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Jalankan perhitungan What-If sambil menampilkan popup loading yang sama
  /// dengan popup "Start Calculation" di halaman New Decision. Popup ditutup
  /// setelah perhitungan selesai.
  Future<void> _runSimulation(
    SimulationProvider provider,
    dynamic original,
  ) async {
    if (!await _ensureNewPriorities(provider)) return;
    if (!mounted) return;

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _ProcessingSimulationDialog(),
      ),
    );

    // Jatah What-If belum diambil di sini. Jatah baru dipakai saat user
    // menekan "Try Another Scenario".
    final startedAt = DateTime.now();
    await provider.recalculate();

    // Beri waktu minimum supaya langkah perhitungan terbaca. Perhitungan
    // asli biasanya selesai lebih cepat dari ini.
    const minimumVisible = Duration(milliseconds: 2400);
    final elapsed = DateTime.now().difference(startedAt);
    if (elapsed < minimumVisible) {
      await Future<void>.delayed(minimumVisible - elapsed);
    }
    if (!mounted) return;

    Navigator.of(context).pop(); // tutup popup loading
    if (!mounted) return;

    final simulated = provider.simulatedResult;
    if (simulated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.error ?? 'Unable to calculate this scenario.'),
          backgroundColor: AppColors.error80,
        ),
      );
      return;
    }
    _showSimulationResultModal(context, provider, original);
  }

  void _showSimulationResultModal(
    BuildContext context,
    SimulationProvider provider,
    dynamic original,
  ) {
    final simulated = provider.simulatedResult;
    if (simulated == null) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _SimulationResultModal(
        original: original,
        simulated: simulated,
        rankChanges: provider.rankChanges,
        onTryAgain: () => unawaited(_tryAnotherScenario()),
      ),
    );
  }

  /// "Try Another Scenario" memakai satu jatah What-If lalu kembali ke layar
  /// Decision Results. Hasil simulasi dibiarkan supaya layar itu menampilkan
  /// ranking What-If ke-1, ke-2, atau ke-3. Jatah tidak dipakai bila prioritas
  /// sama dengan sebelumnya atau kuota paket sudah habis.
  Future<void> _tryAnotherScenario() async {
    final provider = context.read<SimulationProvider>();
    final navigator = Navigator.of(context);

    if (!await _ensureNewPriorities(provider)) return;
    if (!mounted) return;

    final allowed = await provider.commitSimulation();
    if (!mounted) return;
    if (!allowed) {
      _showQuotaReachedDialog(context, provider);
      return;
    }

    setState(() => _committed = true);
    navigator.pop(); // tutup modal hasil
    navigator.pop(); // kembali ke layar Decision Results
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _WeightInputRow extends StatefulWidget {
  final String critId;
  final String displayName;
  final double value;
  final ValueChanged<double> onChanged;

  const _WeightInputRow({
    required this.critId,
    required this.displayName,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_WeightInputRow> createState() => _WeightInputRowState();
}

class _WeightInputRowState extends State<_WeightInputRow> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.value));
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant _WeightInputRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_focusNode.hasFocus) return;
    final parsed = double.tryParse(_controller.text.replaceAll(',', '.'));
    if (parsed == null || (parsed - widget.value).abs() >= 0.05) {
      final text = _format(widget.value);
      if (_controller.text != text) _controller.text = text;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _format(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.05) return rounded.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }

  void _onChanged(String raw) {
    final parsed = double.tryParse(raw.replaceAll(',', '.').trim());
    widget.onChanged(
      parsed == null ? 0 : parsed.clamp(0, 100).toDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          border: Border.all(color: AppColors.primary40),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                widget.displayName,
                style: AppTypography.body.copyWith(
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: 96,
              child: TextField(
                key: Key('what-if-input-${widget.critId}'),
                controller: _controller,
                focusNode: _focusNode,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.end,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                style: AppTypography.sectionInnerTitle.copyWith(
                  color: AppColors.primaryDark,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  suffixText: '%',
                  suffixStyle: AppTypography.smallSemibold.copyWith(
                    color: AppColors.primaryDark,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: AppColors.primary20,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.primary60),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.primary60),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.primary88,
                      width: 1.4,
                    ),
                  ),
                ),
                onChanged: _onChanged,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalWeightIndicator extends StatelessWidget {
  final double total;
  final bool isValid;

  const _TotalWeightIndicator({required this.total, required this.isValid});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isValid ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle_outline : Icons.warning_amber_rounded,
            color: isValid ? Colors.green.shade700 : Colors.red.shade700,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Total: ${total.toStringAsFixed(1)}'
            '${isValid ? '' : ' (must equal 100%)'}',
            style: AppTypography.body.copyWith(
              color: isValid ? Colors.green.shade700 : Colors.red.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Simulation Result Modal — shows original vs new ranking
class _SimulationResultModal extends StatelessWidget {
  final dynamic original;
  final dynamic simulated;
  final Map<String, int> rankChanges;
  final VoidCallback onTryAgain;

  const _SimulationResultModal({
    required this.original,
    required this.simulated,
    required this.rankChanges,
    required this.onTryAgain,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.dialogRadius),
      ),
      insetPadding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.dialogPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Simulation Result',
                    style: AppTypography.sectionTitle.copyWith(
                      color: AppColors.textPurple,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.textPurple),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Original Ranking
              _RankingSection(
                title: 'Original Ranking',
                ranking: original.ranking,
              ),
              const SizedBox(height: AppSpacing.lg),

              // New Ranking
              _RankingSection(title: 'New Ranking', ranking: simulated.ranking),
              const SizedBox(height: AppSpacing.md),

              // Note
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primary20,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: AppColors.primary88,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '💡 Changing your priorities changed the ranking.',
                            style: AppTypography.small.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Note: This simulation does not change your original decision.',
                            style: AppTypography.small.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Try Another Scenario button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: onTryAgain,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.buttonRadius,
                      ),
                    ),
                  ),
                  child: Text(
                    'Try Another Scenario',
                    style: AppTypography.buttonLarge,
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

class _RankingSection extends StatelessWidget {
  final String title;
  final List<dynamic> ranking;

  const _RankingSection({required this.title, required this.ranking});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.sectionInnerTitle.copyWith(
            color: AppColors.textPurple,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...ranking.asMap().entries.map((entry) {
          final index = entry.key;
          final ranked = entry.value;
          return _RankItem(
            rank: index + 1,
            name: ranked.alternative.name,
            score: ranked.compositeScore,
            isFirst: index == 0,
          );
        }),
      ],
    );
  }
}

class _RankItem extends StatelessWidget {
  final int rank;
  final String name;
  final double score;
  final bool isFirst;

  const _RankItem({
    required this.rank,
    required this.name,
    required this.score,
    this.isFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          // Rank badge
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isFirst ? AppColors.primary88 : AppColors.primary20,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '#$rank',
                style: AppTypography.smallSemibold.copyWith(
                  color: isFirst ? Colors.white : AppColors.primary88,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Name and score
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (isFirst) const Text('🥇 '),
                    if (rank == 2) const Text('🥈 '),
                    if (rank == 3) const Text('🥉 '),
                    Expanded(
                      child: Text(
                        name,
                        style: AppTypography.body.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Text(
                  score.toStringAsFixed(2),
                  style: AppTypography.small.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Popup loading untuk perhitungan What-If. Tampilannya sama dengan popup
/// "Processing Decisions" di halaman New Decision setelah "Start Calculation".
class _ProcessingSimulationDialog extends StatefulWidget {
  const _ProcessingSimulationDialog();

  @override
  State<_ProcessingSimulationDialog> createState() =>
      _ProcessingSimulationDialogState();
}

class _ProcessingSimulationDialogState
    extends State<_ProcessingSimulationDialog> {
  static const _steps = [
    'Reviewing alternative data',
    'Applying new priorities',
    'Performing normalization',
    'Calculating final scores',
  ];

  Timer? _timer;
  int _completedSteps = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_completedSteps < _steps.length) _completedSteps++;
        if (_completedSteps == _steps.length) timer.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Perhitungan sedang berjalan; popup ditutup oleh layar What-If.
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary88,
                        ),
                      ),
                    ),
                    Text(
                      'Processing Simulation',
                      style: AppTypography.sectionInnerTitle.copyWith(
                        color: AppColors.textPurple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'MyChoice is recalculating options with your new priorities.',
                  textAlign: TextAlign.center,
                  style: AppTypography.small.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 22),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: _completedSteps / _steps.length,
                    minHeight: 12,
                    backgroundColor: AppColors.primary20,
                    color: AppColors.primary88,
                  ),
                ),
                const SizedBox(height: 22),
                for (var index = 0; index < _steps.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          index < _completedSteps
                              ? Icons.check
                              : Icons.circle_outlined,
                          size: 18,
                          color: index < _completedSteps
                              ? AppColors.textPurple
                              : AppColors.primary88,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _steps[index],
                          style: AppTypography.small.copyWith(
                            color: AppColors.textPurple,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
