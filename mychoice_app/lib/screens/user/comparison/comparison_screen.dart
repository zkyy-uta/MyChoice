import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';
import 'package:provider/provider.dart';
import 'package:mychoice_app/features/comparison/presentation/providers/comparison_provider.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_spacing.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';

/// Comparison table screen.
/// Shows a horizontally-scrollable matrix of alternatives × criteria with
/// raw / normalised value toggle and best-performer highlighting.
class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key});

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  bool _showNormalized = false;

  /// Width for the left "criteria names" column on regular screens.
  static const double _leftColWidth = 124.0;

  /// Smallest width for each alternative column before scrolling starts.
  static const double _minAltColWidth = 72.0;

  /// Height of the header row.
  static const double _headerHeight = 62.0;

  /// Height for every data row.
  static const double _rowHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const MobileAppBarBackground(),
        title: const Text('Compare Alternatives'),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Consumer<ComparisonProvider>(
        builder: (context, provider, _) {
          final view = provider.view;
          if (view == null) {
            return const Center(child: Text('No comparison data available.'));
          }

          return Column(
            children: [
              // ── Toggle bar ─────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Show:', style: AppTypography.body),
                    ChoiceChip(
                      label: const Text('Raw'),
                      selected: !_showNormalized,
                      onSelected: (_) =>
                          setState(() => _showNormalized = false),
                    ),
                    ChoiceChip(
                      label: const Text('Normalized'),
                      selected: _showNormalized,
                      onSelected: (_) => setState(() => _showNormalized = true),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // ── Table ──────────────────────────────────────────────────
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontalPadding = constraints.maxWidth < 400
                        ? 12.0
                        : 16.0;
                    final leftColWidth = constraints.maxWidth < 420
                        ? 92.0
                        : _leftColWidth;
                    final alternativeCount = view.alternativeIds.length;
                    final usableWidth = math.max(
                      0.0,
                      constraints.maxWidth -
                          horizontalPadding * 2 -
                          leftColWidth,
                    );
                    // Share the available width between the alternatives so
                    // there is no empty gap when there are only a few columns.
                    // When there are many, each column keeps a readable width
                    // and the table scrolls sideways.
                    final altColWidth = alternativeCount == 0
                        ? _minAltColWidth
                        : math
                              .max(
                                _minAltColWidth,
                                usableWidth / alternativeCount,
                              )
                              .toDouble();

                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        AppSpacing.md,
                        horizontalPadding,
                        AppSpacing.lg,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardRadius,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(
                              AppSpacing.cardRadius,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: leftColWidth,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _HeaderCell(
                                      width: leftColWidth,
                                      height: _headerHeight,
                                      child: Text(
                                        'Criteria',
                                        style: AppTypography.buttonMedium,
                                      ),
                                    ),
                                    ...view.criteriaIds.map((critId) {
                                      final idx = view.criteriaIds.indexOf(
                                        critId,
                                      );
                                      final critName = view.criteriaNames[idx];
                                      return _Cell(
                                        width: leftColWidth,
                                        height: _rowHeight,
                                        alignment: Alignment.centerLeft,
                                        color: idx.isEven
                                            ? AppColors.surface
                                            : AppColors.cardBackground,
                                        child: Text(
                                          critName,
                                          style: AppTypography.small,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 2,
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: view.alternativeIds.map((altId) {
                                      final altIdx = view.alternativeIds
                                          .indexOf(altId);
                                      final altName =
                                          view.alternativeNames[altIdx];
                                      final rank = view.ranks[altId] ?? 0;
                                      final score = view.scores[altId] ?? 0;

                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          _AltHeaderCell(
                                            width: altColWidth,
                                            height: _headerHeight,
                                            name: altName,
                                            rank: rank,
                                            score: score,
                                          ),
                                          ...view.criteriaIds.map((critId) {
                                            final rowIdx = view.criteriaIds
                                                .indexOf(critId);
                                            final isBest = _isBestRaw(
                                              view,
                                              critId,
                                              altId,
                                              _showNormalized,
                                            );
                                            final raw =
                                                view.rawValues[altId]?[critId];
                                            final norm = view
                                                .normalizedValues[altId]?[critId];
                                            final displayVal = _showNormalized
                                                ? norm
                                                : raw;
                                            final text = displayVal != null
                                                ? displayVal.toStringAsFixed(3)
                                                : '—';

                                            return GestureDetector(
                                              onTap: () => _showCellDetail(
                                                context,
                                                critName:
                                                    view.criteriaNames[rowIdx],
                                                altName: altName,
                                                raw: raw,
                                                norm: norm,
                                              ),
                                              child: _Cell(
                                                width: altColWidth,
                                                height: _rowHeight,
                                                alignment:
                                                    Alignment.center,
                                                color: isBest
                                                    ? AppColors.primary20
                                                    : rowIdx.isEven
                                                    ? AppColors.surface
                                                    : AppColors.cardBackground,
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    text,
                                                    style: AppTypography.small
                                                        .copyWith(
                                                          fontWeight: isBest
                                                              ? FontWeight.w700
                                                              : FontWeight
                                                                    .normal,
                                                          color: isBest
                                                              ? AppColors
                                                                    .primaryDark
                                                              : AppColors
                                                                    .textPrimary,
                                                        ),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }),
                                        ],
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Heuristic: the alternative with the highest value wins (works for both
  /// raw and normalized since normalized preserves ordering within a criterion).

  bool _isBestRaw(
    ComparisonView view,
    String critId,
    String altId,
    bool normalized,
  ) {
    final myValues = normalized
        ? view.normalizedValues[altId]
        : view.rawValues[altId];

    final myVal = myValues?[critId];
    if (myVal == null) return false;

    for (final id in view.alternativeIds) {
      if (id == altId) continue;

      final otherValues = normalized
          ? view.normalizedValues[id]
          : view.rawValues[id];

      final other = otherValues?[critId];

      if (other != null && other > myVal) {
        return false;
      }
    }

    return true;
  }

  void _showCellDetail(
    BuildContext context, {
    required String critName,
    required String altName,
    double? raw,
    double? norm,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(altName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Criterion: $critName', style: AppTypography.body),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Raw value: ${raw?.toStringAsFixed(4) ?? '—'}',
              style: AppTypography.body,
            ),
            Text(
              'Normalized: ${norm?.toStringAsFixed(4) ?? '—'}',
              style: AppTypography.body,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper cell widgets
// ─────────────────────────────────────────────────────────────────────────────

class _HeaderCell extends StatelessWidget {
  final double width;
  final double height;
  final Widget child;

  const _HeaderCell({
    required this.width,
    required this.height,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.primary20,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
          right: BorderSide(color: AppColors.border),
        ),
      ),
      alignment: Alignment.centerLeft,
      child: child,
    );
  }
}

class _AltHeaderCell extends StatelessWidget {
  final double width;
  final double height;
  final String name;
  final int rank;
  final double score;

  const _AltHeaderCell({
    required this.width,
    required this.height,
    required this.name,
    required this.rank,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primary20,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
          right: BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              name,
              style: AppTypography.small.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPurple,
                fontSize: 11,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '#$rank • ${score.toStringAsFixed(1)}%',
                style: AppTypography.extraSmallSemibold.copyWith(
                  color: AppColors.textWhite,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final double width;
  final double height;
  final Color color;
  final Alignment alignment;
  final Widget child;

  const _Cell({
    required this.width,
    required this.height,
    required this.color,
    required this.child,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        border: Border(
          bottom: BorderSide(color: AppColors.divider),
          right: BorderSide(color: AppColors.border),
        ),
      ),
      alignment: alignment,
      child: child,
    );
  }
}
