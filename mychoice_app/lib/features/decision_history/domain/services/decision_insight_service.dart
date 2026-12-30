import 'dart:math' as math;

import '../entities/decision_history.dart';

/// Kinds of decision-making patterns shown in Premium Decision Insight.
enum DecisionPatternKind {
  priority,
  focus,
  category,
  reflection,
}

/// One pattern found in the user's decision history.
class DecisionPatternInsight {
  const DecisionPatternInsight({
    required this.kind,
    required this.title,
    required this.description,
  });

  final DecisionPatternKind kind;
  final String title;
  final String description;
}

/// Lifecycle stage of a single decision.
enum DecisionLifecycleStage { created, evaluated, reviewed }

/// Lifecycle record for one decision.
class DecisionLifecycleItem {
  const DecisionLifecycleItem({
    required this.id,
    required this.title,
    required this.category,
    required this.createdAt,
    required this.evaluatedAt,
    required this.reviewedAt,
    required this.stage,
    required this.rating,
    required this.hasReview,
  });

  final String id;
  final String title;
  final String category;
  final DateTime createdAt;
  final DateTime? evaluatedAt;
  final DateTime? reviewedAt;
  final DecisionLifecycleStage stage;
  final int rating;
  final bool hasReview;
}

/// Aggregated decision lifecycle counts plus the latest decision records.
class DecisionLifecycle {
  const DecisionLifecycle({
    required this.total,
    required this.createdCount,
    required this.evaluatedCount,
    required this.reviewedCount,
    required this.items,
  });

  final int total;
  final int createdCount;
  final int evaluatedCount;
  final int reviewedCount;
  final List<DecisionLifecycleItem> items;
}

/// Complete Premium Decision Insight result.
class DecisionInsightSummary {
  const DecisionInsightSummary({
    required this.decisionCount,
    required this.confidenceScore,
    required this.confidenceLabel,
    required this.confidenceExplanation,
    required this.outcomeStrength,
    required this.satisfaction,
    required this.reflectionRate,
    required this.patterns,
    required this.lifecycle,
  });

  final int decisionCount;

  /// 0-100 overall confidence score.
  final double confidenceScore;
  final String confidenceLabel;
  final String confidenceExplanation;

  /// 0-100 average strength of the selected result.
  final double outcomeStrength;

  /// 0-100 satisfaction from user ratings (0 when there is no rating yet).
  final double satisfaction;

  /// 0-100 share of decisions that have a rating or review.
  final double reflectionRate;

  final List<DecisionPatternInsight> patterns;
  final DecisionLifecycle lifecycle;
}

/// Pure calculation service for Premium Decision Insight.
/// It only reads [DecisionHistory] data and does not change the SAW result.
class DecisionInsightService {
  DecisionInsightService._();

  static DecisionInsightSummary analyze(List<DecisionHistory> histories) {
    final decisions = List<DecisionHistory>.of(histories)
      ..sort((a, b) => b.decisionDate.compareTo(a.decisionDate));
    final count = decisions.length;

    if (count == 0) {
      return DecisionInsightSummary(
        decisionCount: 0,
        confidenceScore: 0,
        confidenceLabel: 'No data yet',
        confidenceExplanation:
            'Complete a decision and rate it to build your confidence '
            'insight.',
        outcomeStrength: 0,
        satisfaction: 0,
        reflectionRate: 0,
        patterns: const [
          DecisionPatternInsight(
            kind: DecisionPatternKind.priority,
            title: 'No pattern yet',
            description:
                'Create decisions with criteria and weights to reveal your '
                'decision-making patterns.',
          ),
        ],
        lifecycle: const DecisionLifecycle(
          total: 0,
          createdCount: 0,
          evaluatedCount: 0,
          reviewedCount: 0,
          items: [],
        ),
      );
    }

    // Outcome strength: average of the normalized final scores (0-100).
    final normalizedScores = decisions.map(
      (d) => (d.score > 1.5 ? d.score / 100 : d.score).clamp(0.0, 1.0),
    );
    final outcomeStrength =
        normalizedScores.fold<double>(0, (sum, s) => sum + s) / count * 100;

    // Satisfaction: average user rating (1-5) converted to 0-100.
    final rated = decisions.where((d) => d.rating > 0).toList();
    final satisfaction = rated.isEmpty
        ? 0.0
        : rated.fold<double>(0, (sum, d) => sum + d.rating) /
              rated.length /
              5 *
              100;

    // Reflection: share of decisions that have a rating or review.
    final reviewedCount = decisions
        .where((d) => d.rating > 0 || (d.review ?? '').trim().isNotEmpty)
        .length;
    final reflectionRate = reviewedCount / count * 100;

    // Confidence blends outcome strength, satisfaction, and reflection.
    // When the user has never rated a decision, the satisfaction part is
    // shared between the two components that do have data.
    final double confidenceScore;
    if (rated.isEmpty) {
      confidenceScore = outcomeStrength * 0.65 + reflectionRate * 0.35;
    } else {
      confidenceScore =
          outcomeStrength * 0.5 +
          satisfaction * 0.3 +
          reflectionRate * 0.2;
    }

    final String label;
    if (confidenceScore >= 80) {
      label = 'Very confident';
    } else if (confidenceScore >= 60) {
      label = 'Confident';
    } else if (confidenceScore >= 40) {
      label = 'Moderately confident';
    } else {
      label = 'Still exploring';
    }

    final confidenceExplanation = rated.isEmpty
        ? 'Based on the strength of your chosen results and how often you '
              'reflect. Rate your decisions to make this insight sharper.'
        : 'Based on result strength, your ratings, and how often you review '
              'your decisions.';

    // ---- Patterns ----
    final priorityTotals = <String, double>{};
    final priorityCounts = <String, int>{};
    for (final decision in decisions) {
      for (final entry in decision.priorities.entries) {
        final value = entry.value;
        if (value is! num) continue;
        priorityTotals.update(
          entry.key,
          (total) => total + value.toDouble(),
          ifAbsent: () => value.toDouble(),
        );
        priorityCounts.update(
          entry.key,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final averagePriorities = priorityTotals.entries
        .map(
          (entry) => MapEntry(
            entry.key,
            entry.value / (priorityCounts[entry.key] ?? 1),
          ),
        )
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final categoryCounts = <String, int>{};
    for (final decision in decisions) {
      categoryCounts.update(
        decision.category,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final rankedCategories = categoryCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final patterns = <DecisionPatternInsight>[];

    if (averagePriorities.isNotEmpty) {
      final top = averagePriorities.first;
      patterns.add(
        DecisionPatternInsight(
          kind: DecisionPatternKind.priority,
          title: 'You lead with ${top.key}',
          description:
              '${top.key} averages ${top.value.round()}% of your weight '
              'across your decisions. It is your strongest decision driver.',
        ),
      );

      final totalWeight = averagePriorities.fold<double>(
        0,
        (sum, entry) => sum + entry.value,
      );
      final topShare = totalWeight <= 0
          ? 0.0
          : top.value / totalWeight * 100;
      if (topShare >= 40) {
        patterns.add(
          DecisionPatternInsight(
            kind: DecisionPatternKind.focus,
            title: 'Focused evaluator',
            description:
                'One criterion carries about ${topShare.round()}% of your '
                'weight. You prefer a clear main priority over a balanced '
                'spread.',
          ),
        );
      } else {
        patterns.add(
          DecisionPatternInsight(
            kind: DecisionPatternKind.focus,
            title: 'Balanced evaluator',
            description:
                'Your weights stay spread across criteria, so you weigh '
                'several factors together before you choose.',
          ),
        );
      }
    } else {
      patterns.add(
        const DecisionPatternInsight(
          kind: DecisionPatternKind.priority,
          title: 'No priority pattern yet',
          description:
              'Your decisions have no stored weights. Set priorities to '
              'reveal what you value most.',
        ),
      );
    }

    if (rankedCategories.isNotEmpty) {
      final topCategory = rankedCategories.first;
      final share = topCategory.value / count * 100;
      patterns.add(
        DecisionPatternInsight(
          kind: DecisionPatternKind.category,
          title: 'You decide most about ${topCategory.key}',
          description:
              '${topCategory.value} of $count decisions (${share.round()}%) '
              'are in ${topCategory.key}. ${rankedCategories.length} '
              'categor${rankedCategories.length == 1 ? 'y' : 'ies'} used in '
              'total.',
        ),
      );
    }

    if (rated.isNotEmpty) {
      final averageRating =
          rated.fold<double>(0, (sum, d) => sum + d.rating) / rated.length;
      patterns.add(
        DecisionPatternInsight(
          kind: DecisionPatternKind.reflection,
          title: 'You review your decisions',
          description:
              'You rated ${rated.length} of $count decisions with an average '
              'of ${averageRating.toStringAsFixed(1)} out of 5 stars. '
              'Reflection helps you trust your choices.',
        ),
      );
    } else {
      patterns.add(
        const DecisionPatternInsight(
          kind: DecisionPatternKind.reflection,
          title: 'Reflection habit not started',
          description:
              'Add a star rating and review in History after each decision '
              'to strengthen your confidence insight.',
        ),
      );
    }

    // ---- Lifecycle ----
    final lifecycleItems = <DecisionLifecycleItem>[];
    var evaluatedCount = 0;
    var lifecycleReviewedCount = 0;
    for (final decision in decisions) {
      final createdAt = decision.createdAt;
      final evaluatedAt = decision.decisionDate;
      final hasReview =
          decision.rating > 0 || (decision.review ?? '').trim().isNotEmpty;
      final hasEvaluation =
          decision.score > 0 ||
          (decision.finalOption ?? '').trim().isNotEmpty ||
          decision.decisionDate.isAfter(decision.createdAt);
      final reviewedAt = hasReview ? decision.updatedAt : null;
      if (hasEvaluation) evaluatedCount++;
      if (hasReview) lifecycleReviewedCount++;
      final stage = hasReview
          ? DecisionLifecycleStage.reviewed
          : hasEvaluation
          ? DecisionLifecycleStage.evaluated
          : DecisionLifecycleStage.created;
      lifecycleItems.add(
        DecisionLifecycleItem(
          id: decision.id,
          title: decision.title,
          category: decision.category,
          createdAt: createdAt,
          evaluatedAt: hasEvaluation ? evaluatedAt : null,
          reviewedAt: reviewedAt,
          stage: stage,
          rating: decision.rating,
          hasReview: hasReview,
        ),
      );
    }

    return DecisionInsightSummary(
      decisionCount: count,
      confidenceScore: confidenceScore.clamp(0, 100).toDouble(),
      confidenceLabel: label,
      confidenceExplanation: confidenceExplanation,
      outcomeStrength: outcomeStrength.clamp(0, 100).toDouble(),
      satisfaction: satisfaction.clamp(0, 100).toDouble(),
      reflectionRate: reflectionRate.clamp(0, 100).toDouble(),
      patterns: patterns,
      lifecycle: DecisionLifecycle(
        total: count,
        createdCount: count,
        evaluatedCount: evaluatedCount,
        reviewedCount: lifecycleReviewedCount,
        items: lifecycleItems,
      ),
    );
  }
}

/// Keeps the import used even if math is added later in this service.
// ignore: unused_element
double _clampPercent(double value) => math.min(100, math.max(0, value));
