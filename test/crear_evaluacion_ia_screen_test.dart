import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/models/notas_docente.dart';
import 'package:lvc_platform/providers/notas_docente_provider.dart';
import 'package:lvc_platform/screens/dashboard/docente/tareas/crear_evaluacion_ia_screen.dart';

MateriaDocenteNotas _materiaPrueba() => MateriaDocenteNotas(
      asignacionId: 1,
      esTitular: true,
      materiaId: 10,
      materiaNombre: 'Matemáticas',
      materiaCodigo: 'MAT',
      gradoId: 1,
      gradoMateriaId: 100,
      gradoNombre: '1ro Secundaria',
      nivelNombre: 'Secundaria',
      paraleloId: 1,
      paraleloNombre: 'A',
      turnoNombre: 'Mañana',
      periodoAcademicoId: 2026,
      periodoNombre: 'Gestión 2026',
      periodoEvaluacionId: 1,
      trimestreNombre: '1er Trimestre',
      totalEstudiantes: 25,
      totalEvaluaciones: 2,
      evaluacionesSer: 0,
      evaluacionesSaber: 1,
      evaluacionesHacer: 1,
      calificacionesRegistradas: 0,
      estudiantesConNotaFinal: 0,
      aprobados: 0,
      reprobados: 0,
    );

Widget _wrap({
  CodigoDimension? dimensionInicial,
  bool bloquearDimension = false,
}) {
  return ProviderScope(
    overrides: [
      temarioProvider(100).overrideWith((ref) async => const []),
    ],
    child: MaterialApp(
      theme: ThemeData.light(useMaterial3: true),
      home: CrearEvaluacionIaScreen(
        materia: _materiaPrueba(),
        dimensionInicial: dimensionInicial,
        bloquearDimension: bloquearDimension,
      ),
    ),
  );
}

void main() {
  testWidgets('evaluación virtual solo habilita SABER y HACER', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    final dropdown = find.byKey(const ValueKey('ia_dimension_dropdown'));
    expect(dropdown, findsOneWidget);
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();

    expect(find.text('SABER (40%) - Teoría'), findsWidgets);
    expect(find.text('HACER (45%) - Práctica'), findsOneWidget);
    expect(find.text('SER (10%) - Valores'), findsNothing);
    expect(find.text('AUTO (5%) - Autoevaluación'), findsNothing);
  });

  testWidgets('normaliza dimensionInicial SER a SABER', (tester) async {
    await tester.pumpWidget(_wrap(dimensionInicial: CodigoDimension.ser));
    await tester.pumpAndSettle();

    expect(find.text('SABER (40%) - Teoría'), findsOneWidget);
  });

  testWidgets('autoevaluación directa bloquea el selector de dimensión',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        dimensionInicial: CodigoDimension.aut,
        bloquearDimension: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AUTO (5%) - Autoevaluación'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

    final dropdown = tester.widget<DropdownButtonFormField<CodigoDimension>>(
      find.byKey(const ValueKey('ia_dimension_dropdown')),
    );
    expect(dropdown.onChanged, isNull);
  });
}
