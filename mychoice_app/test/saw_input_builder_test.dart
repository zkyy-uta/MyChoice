import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/saw_input_builder.dart';

/// Kriteria Education dan Fashion di katalog berisi angka skala 1-5 atau
/// persen. Kriteria itu harus ikut dihitung, bukan hanya Price.
void main() {
  test('University counts all four criteria, not only Price', () {
    final input = SawInputBuilder.build(
      optionNames: const ['Universitas Indonesia (UI)', 'ITB'],
      specsByOption: const {
        'Universitas Indonesia (UI)': {
          'Price': '12000000',
          'Campus Safety': '4.5',
          'Student Satisfaction': '4.4',
          'Job Placement Rate': '85',
        },
        'ITB': {
          'Price': '14000000',
          'Campus Safety': '4.7',
          'Student Satisfaction': '4.6',
          'Job Placement Rate': '90',
        },
      },
      catalogPrices: const {},
      selectedCriteria: const [
        'Price',
        'Campus Safety',
        'Student Satisfaction',
        'Job Placement Rate',
      ],
      priorities: const {
        'Price': 25,
        'Campus Safety': 15,
        'Student Satisfaction': 25,
        'Job Placement Rate': 35,
      },
    );

    expect(input, isNotNull);
    expect(input!.excludedCriteria, isEmpty);
    expect(input.matrix.criteria.map((c) => c.name), [
      'Price',
      'Campus Safety',
      'Student Satisfaction',
      'Job Placement Rate',
    ]);
    expect(input.weights.length, 4);
    expect(
      input.weights.values.fold<double>(0, (sum, value) => sum + value),
      closeTo(100, 0.001),
    );
    expect(input.matrix.values['alt_0']!['job_placement_rate'], 85);
    expect(input.matrix.values['alt_1']!['campus_safety'], 4.7);
  });

  test('Dress counts only Price because the other values are labels', () {
    final input = SawInputBuilder.build(
      optionNames: const ['Zara Midi Dress', 'H&M Wrap Dress'],
      specsByOption: const {
        'Zara Midi Dress': {
          'Price': '699000',
          'Style': 'Elegant classic',
          'Material': 'Woven fabric',
        },
        'H&M Wrap Dress': {
          'Price': '499000',
          'Style': 'Casual modern',
          'Material': 'Knitted fabric',
        },
      },
      catalogPrices: const {},
      selectedCriteria: const ['Price', 'Style', 'Material'],
      priorities: const {'Price': 40, 'Style': 30, 'Material': 30},
    );

    expect(input, isNotNull);
    expect(input!.excludedCriteria, ['Style', 'Material']);
    expect(input.matrix.criteria.map((c) => c.name), ['Price']);
    expect(input.weights['price'], 100);
  });

  test('a descriptive criterion is skipped even when its text has a number', () {
    final input = SawInputBuilder.build(
      optionNames: const ['Course A', 'Course B'],
      specsByOption: const {
        'Course A': {'Price': '499000', 'Level': '2', 'Type': '3 modules'},
        'Course B': {'Price': '699000', 'Level': '3', 'Type': '5 modules'},
      },
      catalogPrices: const {},
      selectedCriteria: const ['Price', 'Level', 'Type'],
      priorities: const {'Price': 50, 'Level': 25, 'Type': 25},
    );

    expect(input, isNotNull);
    expect(input!.excludedCriteria, ['Level', 'Type']);
    expect(input.matrix.criteria.map((c) => c.name), ['Price']);
  });

  test('Certification counts duration, exam fee and validity, not Level', () {
    final input = SawInputBuilder.build(
      optionNames: const ['Microsoft Azure AZ-900', 'CompTIA Security+'],
      specsByOption: const {
        'Microsoft Azure AZ-900': {
          'Price': '1500000',
          'Exam fee': 'Rp 2.640.000',
          'Study duration': '2 hours exam',
          'Validity period': 'Lifetime',
          'Level': 'Beginner',
        },
        'CompTIA Security+': {
          'Price': '1800000',
          'Exam fee': 'Rp 3.500.000',
          'Study duration': '90 minutes exam',
          'Validity period': '3 years',
          'Level': 'Advanced',
        },
      },
      catalogPrices: const {},
      selectedCriteria: const [
        'Price',
        'Exam fee',
        'Study duration',
        'Validity period',
        'Level',
      ],
      priorities: const {
        'Price': 20,
        'Exam fee': 30,
        'Study duration': 20,
        'Validity period': 30,
        'Level': 0,
      },
    );

    expect(input, isNotNull);
    expect(input!.excludedCriteria, ['Level']);
    expect(input.matrix.criteria.map((c) => c.name), [
      'Price',
      'Exam fee',
      'Study duration',
      'Validity period',
    ]);
    expect(input.weights.values.fold<double>(0, (sum, v) => sum + v), 100);
    // "2 hours exam" → 120 menit, "3 years" → 36 bulan, "Lifetime" paling lama.
    expect(input.matrix.values['alt_0']!['study_duration'], 120);
    expect(input.matrix.values['alt_1']!['validity_period'], 36);
    expect(input.matrix.values['alt_0']!['validity_period'], 9999);
  });

  test('a money value on a non-price criterion is read as an amount', () {
    final input = SawInputBuilder.build(
      optionNames: const ['Microsoft Azure AZ-900', 'CompTIA A+'],
      specsByOption: const {
        'Microsoft Azure AZ-900': {
          'Exam fee': 'Rp 2.640.000',
          'Study duration': '45 minutes exam',
        },
        'CompTIA A+': {
          'Exam fee': 'Rp 3.500.000',
          'Study duration': '90 minutes exam',
        },
      },
      catalogPrices: const {},
      selectedCriteria: const ['Exam fee', 'Study duration'],
      priorities: const {'Exam fee': 70, 'Study duration': 30},
    );

    expect(input, isNotNull);
    expect(input!.excludedCriteria, isEmpty);
    // "Rp 2.640.000" harus 2640000, bukan 2.64.
    expect(input.matrix.values['alt_0']!['exam_fee'], 2640000);
    expect(input.matrix.values['alt_1']!['exam_fee'], 3500000);
    expect(input.matrix.values['alt_0']!['study_duration'], 45);
  });

  test('a money range counts as its highest amount', () {
    final input = SawInputBuilder.build(
      optionNames: const ['Universitas Indonesia (UI)', 'Binus'],
      specsByOption: const {
        'Universitas Indonesia (UI)': {
          'Tuition fee': 'Rp 0 - 10.000.000/semester',
        },
        'Binus': {'Tuition fee': 'Rp 15,000,000 - 22,000,000/semester'},
      },
      catalogPrices: const {},
      selectedCriteria: const ['Tuition fee'],
      priorities: const {'Tuition fee': 100},
    );

    expect(input, isNotNull);
    expect(input!.matrix.values['alt_0']!['tuition_fee'], 10000000);
    expect(input.matrix.values['alt_1']!['tuition_fee'], 22000000);
  });

  test('Ranking and Language are skipped even when they contain numbers', () {
    final input = SawInputBuilder.build(
      optionNames: const ['UI', 'ITB'],
      specsByOption: const {
        'UI': {'Tuition fee': '10000000', 'Ranking': '#1 Indonesia', 'Language': '2'},
        'ITB': {'Tuition fee': '12500000', 'Ranking': 'Top 10 Indonesia', 'Language': '3'},
      },
      catalogPrices: const {},
      selectedCriteria: const ['Tuition fee', 'Ranking', 'Language'],
      priorities: const {'Tuition fee': 60, 'Ranking': 20, 'Language': 20},
    );

    expect(input, isNotNull);
    expect(input!.excludedCriteria, ['Ranking', 'Language']);
    expect(input.matrix.criteria.map((c) => c.name), ['Tuition fee']);
  });

  test('a criterion with plain text stays excluded', () {
    final input = SawInputBuilder.build(
      optionNames: const ['Dress A', 'Dress B'],
      specsByOption: const {
        'Dress A': {'Price': '699000', 'Style': 'Elegant classic'},
        'Dress B': {'Price': '499000', 'Style': 'Casual modern'},
      },
      catalogPrices: const {},
      selectedCriteria: const ['Price', 'Style'],
      priorities: const {'Price': 50, 'Style': 50},
    );

    expect(input, isNotNull);
    expect(input!.excludedCriteria, ['Style']);
    expect(input.matrix.criteria.map((c) => c.name), ['Price']);
    expect(input.weights['price'], 100);
  });

  test('parseCriterionValues returns null when one option has no number', () {
    // Monitor `Screen size` di katalog tidak punya nilai `size`, jadi kriteria
    // ini tidak boleh masuk daftar yang bisa diberi bobot.
    final values = SawInputBuilder.parseCriterionValues(
      criterion: 'Screen Size',
      optionNames: const ['Monitor A', 'Monitor B'],
      specsByOption: const {
        'Monitor A': {'Price': '2000000'},
        'Monitor B': {'Price': '3000000', 'Screen Size': '27 inch'},
      },
      catalogPrices: const {},
    );
    expect(values, isNull);
    expect(
      SawInputBuilder.parseCriterionValue(
        criterion: 'Screen Size',
        specs: const {'Screen Size': '27 inch'},
      ),
      27,
    );
    expect(
      SawInputBuilder.parseCriterionValue(criterion: 'Screen Size'),
      isNull,
    );

    final price = SawInputBuilder.parseCriterionValues(
      criterion: 'Price',
      optionNames: const ['Monitor A', 'Monitor B'],
      specsByOption: const {'Monitor A': <String, String>{}, 'Monitor B': <String, String>{}},
      catalogPrices: const {'Monitor A': 2000000, 'Monitor B': 3000000},
    );
    expect(price, {'Monitor A': 2000000, 'Monitor B': 3000000});
  });

  test('Price Rp 0 (program gratis) dihitung sebagai nilai 0', () {
    expect(
      SawInputBuilder.parseCriterionValue(
        criterion: 'Price',
        specs: const {'Price': 'Rp 0'},
      ),
      0,
    );
    expect(
      SawInputBuilder.parseCriterionValue(
        criterion: 'Harga',
        specs: const {'Harga': 'Rp 0'},
      ),
      0,
    );
    // Harga katalog 0 dipakai bila teks spesifikasi tidak memuat harga.
    expect(
      SawInputBuilder.parseCriterionValue(
        criterion: 'Price',
        specs: const {},
        catalogPrice: 0,
      ),
      0,
    );
    final values = SawInputBuilder.parseCriterionValues(
      criterion: 'Price',
      optionNames: const ['Program Gratis', 'Program Berbayar'],
      specsByOption: const {
        'Program Gratis': {'Price': 'Rp 0'},
        'Program Berbayar': {'Price': 'Rp 0'},
      },
      catalogPrices: const {'Program Gratis': 0, 'Program Berbayar': 0},
    );
    expect(values, {'Program Gratis': 0, 'Program Berbayar': 0});
  });

  test('Price campuran 0 dan positif memakai nilai aslinya', () {
    final values = SawInputBuilder.parseCriterionValues(
      criterion: 'Price',
      optionNames: const ['Program Gratis', 'Program Berbayar'],
      specsByOption: const {
        'Program Gratis': {'Price': 'Rp 0'},
        'Program Berbayar': {'Price': 'Rp 150.000'},
      },
      catalogPrices: const {'Program Gratis': 0, 'Program Berbayar': 150000},
    );
    expect(values, {'Program Gratis': 0, 'Program Berbayar': 150000});

    // Tanpa teks harga di spesifikasi, harga katalog tetap dipakai.
    final fromCatalog = SawInputBuilder.parseCriterionValues(
      criterion: 'Price',
      optionNames: const ['Program Gratis', 'Program Berbayar'],
      specsByOption: const {
        'Program Gratis': {},
        'Program Berbayar': {},
      },
      catalogPrices: const {'Program Gratis': 0, 'Program Berbayar': 250000},
    );
    expect(fromCatalog, {'Program Gratis': 0, 'Program Berbayar': 250000});
  });
}
