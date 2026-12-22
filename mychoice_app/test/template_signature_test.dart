import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/subcategory_defaults.dart';
import 'package:mychoice_app/features/decision_engine/data/services/decision_explanation_service.dart';

/// The template migrations must use the same priority sets that Create Decision
/// applies by default and with "Split evenly". If a priority set changes, this
/// test fails instead of silently losing template matches (and using AI tokens).
const List<String> _migrationPaths = [
  'supabase/migrations/20261213000000_seed_decision_explanation_templates.sql',
  'supabase/migrations/20261222000000_seed_equal_priority_decision_explanation_templates.sql',
];

void main() {
  late Map<String, Set<String>> templateSignatures;

  setUpAll(() {
    templateSignatures = {};
    for (final path in _migrationPaths) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: 'Migration file is missing.');
      final sql = file.readAsStringSync();
      // Only read the insert block. A file can also delete old rows, and those
      // signatures must not count as templates.
      final insertAt = sql.indexOf(
        'insert into public.decision_explanation_templates',
      );
      expect(insertAt, greaterThan(-1), reason: 'No insert block in $path.');
      for (final match in RegExp(
        r"'([a-z ]+)',\s*'([a-z0-9_=|.]+)'",
      ).allMatches(sql.substring(insertAt))) {
        if (!match.group(2)!.contains('=')) continue;
        templateSignatures
            .putIfAbsent(match.group(1)!.trim(), () => <String>{})
            .add(match.group(2)!.trim());
      }
    }
  });

  test('every subcategory has a default and an equal priority template', () {
    expect(
      templateSignatures.keys.toSet(),
      SubcategoryDefaults.prioritiesBySubcategory.keys
          .map((name) => name.toLowerCase())
          .toSet(),
    );
    for (final entry in templateSignatures.entries) {
      expect(
        entry.value.length,
        2,
        reason:
            'Subcategory "${entry.key}" must have one default and one equal '
            'priority template, found ${entry.value.length}.',
      );
    }
  });

  test('every default template signature matches the default priorities', () {
    for (final entry in SubcategoryDefaults.prioritiesBySubcategory.entries) {
      final subcategory = entry.key.toLowerCase();
      final expected = DecisionExplanationService.buildSignature(
        criteriaMap: const {},
        weights: const {},
        priorities: entry.value,
      );
      expect(
        templateSignatures[subcategory],
        contains(expected),
        reason:
            'Signature for "$subcategory" does not match its default '
            'priorities. Update the migration or the default priorities.',
      );
    }
  });

  test('every equal template signature matches Split evenly', () {
    for (final subcategory in SubcategoryDefaults.criteriaBySubcategory.keys) {
      final key = subcategory.toLowerCase();
      final expected = DecisionExplanationService.buildSignature(
        criteriaMap: const {},
        weights: const {},
        priorities: SubcategoryDefaults.equalPrioritiesFor(subcategory),
      );
      expect(
        templateSignatures[key],
        contains(expected),
        reason:
            'Equal priority signature for "$key" does not match the '
            'Split evenly priorities. Update the migration.',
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
      final equal = SubcategoryDefaults.equalPrioritiesFor(entry.key);
      expect(
        equal.keys.toSet(),
        criteria.toSet(),
        reason: 'Equal priorities differ from criteria for ${entry.key}.',
      );
      expect(
        equal.values.fold<double>(0, (sum, v) => sum + v),
        100,
        reason: 'Equal priorities for ${entry.key} do not add up to 100.',
      );
    }
  });
}
