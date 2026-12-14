import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/data/repositories/decision_engine_repository_impl.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/priority_setting/domain/usecases/auto_balance_usecase.dart';
import 'package:mychoice_app/features/what_if_simulation/domain/usecases/recalculate_simulation_usecase.dart';
import 'package:mychoice_app/features/what_if_simulation/presentation/providers/simulation_provider.dart';
import 'package:mychoice_app/screens/user/decision/what_if_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Run Simulation does not use a What-If, Try Another Scenario does',
    (WidgetTester tester) async {
      final setup = await _setUpSimulation();
      final simulationProvider = setup.provider;
      simulationProvider.adjustWeight('price', 0);
      simulationProvider.adjustWeight('quality', 100);

      await tester.pumpWidget(
        ChangeNotifierProvider<SimulationProvider>.value(
          value: simulationProvider,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const WhatIfScreen(),
                    ),
                  ),
                  child: const Text('Open What-If'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open What-If'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Run Simulation'));
      await tester.tap(find.text('Run Simulation'));
      await tester.pump();
      // Popup loading perhitungan tampil sebelum modal hasil.
      expect(find.text('Processing Simulation'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Simulation Result'), findsOneWidget);
      // Menghitung simulasi belum memakai jatah What-If.
      expect(simulationProvider.simulationCount, 0);

      await tester.tap(find.text('Try Another Scenario'));
      await tester.pumpAndSettle();

      // Satu jatah terpakai, layar kembali ke halaman hasil keputusan, dan
      // hasil simulasi tetap ada untuk ditampilkan.
      expect(find.text('Open What-If'), findsOneWidget);
      expect(find.text('Run Simulation'), findsNothing);
      expect(simulationProvider.simulationCount, 1);
      expect(simulationProvider.simulatedResult, isNotNull);

      simulationProvider.dispose();
    },
  );

  test('each commit uses one What-If and remembers its priorities', () async {
    final setup = await _setUpSimulation();
    final provider = setup.provider;

    provider.adjustWeight('price', 0);
    provider.adjustWeight('quality', 100);
    await provider.recalculate();
    expect(await provider.commitSimulation(), isTrue);
    expect(provider.simulationCount, 1);

    provider.adjustWeight('price', 20);
    provider.adjustWeight('quality', 80);
    await provider.recalculate();
    expect(provider.usesSamePrioritiesAsPrevious(), isFalse);
    expect(await provider.commitSimulation(), isTrue);
    expect(provider.simulationCount, 2);

    provider.dispose();
  });

  testWidgets('closing the What-If screen clears the old simulation output', (
    WidgetTester tester,
  ) async {
    final setup = await _setUpSimulation();
    final simulationProvider = setup.provider;
    simulationProvider.adjustWeight('price', 0);
    simulationProvider.adjustWeight('quality', 100);

    await tester.pumpWidget(
      ChangeNotifierProvider<SimulationProvider>.value(
        value: simulationProvider,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const WhatIfScreen()),
                ),
                child: const Text('Open What-If'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open What-If'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Run Simulation'));
    await tester.tap(find.text('Run Simulation'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(simulationProvider.simulatedResult, isNotNull);

    // Tutup modal hasil, lalu kembali dari layar What-If.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text('Open What-If'), findsOneWidget);
    expect(simulationProvider.simulatedResult, isNull);
    expect(simulationProvider.rankChanges, isEmpty);

    simulationProvider.dispose();
  });

  test(
    'changing priorities during a reserved run does not mark them as used',
    () async {
      final setup = await _setUpSimulation();
      final provider = setup.provider;

      // Jatah pertama diambil dengan prioritas asli (50/50).
      await provider.reserveSimulation();

      // User sempat menggeser slider saat run pertama berjalan. Prioritas ini
      // belum pernah dipakai untuk satu What-If, jadi tidak boleh dianggap
      // "sudah pernah dipakai".
      provider.adjustWeight('price', 0);
      provider.adjustWeight('quality', 100);
      await provider.recalculate();

      expect(provider.usesSamePrioritiesAsPrevious(), isFalse);
      provider.dispose();
    },
  );

  testWidgets('running a What-If with the same priorities shows a warning', (
    WidgetTester tester,
  ) async {
    final setup = await _setUpSimulation();
    final simulationProvider = setup.provider;

    await tester.pumpWidget(
      ChangeNotifierProvider<SimulationProvider>.value(
        value: simulationProvider,
        child: const MaterialApp(home: WhatIfScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Bobot awal sama dengan prioritas asli, jadi belum boleh dijalankan.
    await tester.ensureVisible(find.text('Run Simulation'));
    await tester.tap(find.text('Run Simulation'));
    await tester.pumpAndSettle();

    expect(find.text('Same priorities as before'), findsOneWidget);
    expect(find.text('Try Another Scenario'), findsNothing);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Same priorities as before'), findsNothing);

    simulationProvider.dispose();
  });
}

Future<_SimulationSetup> _setUpSimulation() async {
  final repository = DecisionEngineRepositoryImpl();
  final price = Criterion(
    id: 'price',
    name: 'Price',
    type: CriterionType.cost,
    source: 'suggested',
  );
  final quality = Criterion(
    id: 'quality',
    name: 'Quality',
    type: CriterionType.benefit,
    source: 'suggested',
  );
  final alternatives = [
    const Alternative(id: 'a', name: 'Option A', source: 'custom'),
    const Alternative(id: 'b', name: 'Option B', source: 'custom'),
  ];
  final criteria = [price, quality];
  final criteriaMap = {
    for (final criterion in criteria) criterion.id: criterion,
  };
  final matrix = DecisionMatrix(
    alternatives: alternatives,
    criteria: criteria,
    values: {
      'a': {'price': 10, 'quality': 5},
      'b': {'price': 20, 'quality': 10},
    },
  );
  final originalWeights = {'price': 50.0, 'quality': 50.0};
  final originalResult = await repository.calculate(
    matrix: matrix,
    weights: originalWeights,
    criteriaMap: criteriaMap,
  );

  final provider =
      SimulationProvider(
        recalculateUseCase: RecalculateSimulationUseCase(
          repository: repository,
        ),
        autoBalanceUseCase: AutoBalanceUseCase(),
      )..initialize(
        originalResult: originalResult,
        matrix: matrix,
        criteriaMap: criteriaMap,
        originalWeights: originalWeights,
        category: 'Education',
        subcategory: 'Course',
      );

  return _SimulationSetup(provider);
}

class _SimulationSetup {
  const _SimulationSetup(this.provider);

  final SimulationProvider provider;
}
