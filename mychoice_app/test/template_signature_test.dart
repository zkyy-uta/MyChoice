import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/subcategory_defaults.dart';
import 'package:mychoice_app/features/decision_engine/data/services/decision_explanation_service.dart';

/// The template migrations must use the same priority sets that Create Decision
/// applies by default. If a default priority changes, this test fails instead
/// of silently losing template matches (and using AI tokens).
const List<String> _migrationPaths = [
  'supabase/migrations/20261213000000_seed_decision_explanation_templates.sql',
  'supabase/migrations/20261224000000_add_upperwear_lowerwear_taxonomy.sql',
];

void main() {
  late Map<String, String> templateSignatures;

  setUpAll(() {
    templateSignatures = {};
    for (final path in _migrationPaths) {
      final file = File(path);
      expect(
        file.existsSync(),
        isTrue,
        reason: 'Migration file is missing: $path',
      );
      final sql = file.readAsStringSync();
      // Only read the insert block. The old seed file also deletes starter
      // rows, and those signatures must not count as templates.
      final insertAt = sql.indexOf(
        'insert into public.decision_explanation_templates',
      );
      expect(
        insertAt,
        greaterThan(-1),
        reason: 'No insert block in migration: $path',
      );
      for (final match in RegExp(
        r"'([a-z ]+)',\s*'([a-z0-9_=|.]+)'",
      ).allMatches(sql.substring(insertAt))) {
        if (match.group(2)!.contains('=')) {
          templateSignatures[match.group(1)!.trim()] = match.group(2)!.trim();
        }
      }
    }
  });

  test('the migrations seed one template for every subcategory', () {
    expect(templateSignatures.length, 20);
    expect(
      templateSignatures.keys.toSet(),
      SubcategoryDefaults.prioritiesBySubcategory.keys
          .map((name) => name.toLowerCase())
          .toSet(),
    );
  });

  test('every template signature matches the default priorities', () {
    for (final entry in SubcategoryDefaults.prioritiesBySubcategory.entries) {
      final subcategory = entry.key.toLowerCase();
      final expected = DecisionExplanationService.buildSignature(
        criteriaMap: const {},
        weights: const {},
        priorities: entry.value,
      );
      expect(
        templateSignatures[subcategory],
        expected,
        reason:
            'Signature for "$subcategory" does not match its default '
            'priorities. Update the migration or the default priorities.',
      );
    }
  });

  test('default priorities cover the default criteria and add up to 100', () {
    for (final entry in SubcategoryDefaults.prioritiesBySubcategory.entries) {
      final criteria = SubcategoryDefaults.criteriaBySubcategory[entry.key];
      expect(criteria, isNotNull, reason: 'No criteria for ${entry.key}.');
      expect(
        entry.value.keys.toSet(),
        criteria!.toSet(),
        reason: 'Priority names differ from criteria for ${entry.key}.',
      );
      final total = entry.value.values.fold<double>(0, (sum, v) => sum + v);
      expect(total, 100, reason: 'Priorities for ${entry.key} total $total.');
    }
  });
}
