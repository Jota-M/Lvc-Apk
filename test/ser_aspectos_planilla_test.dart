import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/models/notas_docente.dart';
import 'package:lvc_platform/providers/notas_docente_provider.dart';
import 'package:lvc_platform/screens/dashboard/docente/tareas/configurar_ser_screen.dart';
import 'package:lvc_platform/screens/dashboard/docente/tareas/planilla_ser_screen.dart';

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
      totalEstudiantes: 2,
      totalEvaluaciones: 3,
      evaluacionesSer: 3,
      evaluacionesSaber: 0,
      evaluacionesHacer: 0,
      calificacionesRegistradas: 0,
      estudiantesConNotaFinal: 0,
      aprobados: 0,
      reprobados: 0,
    );

Evaluacion _aspecto(int id, String nombre) => Evaluacion(
      id: id,
      asignacionDocenteId: 1,
      dimensionEvaluacionId: 1,
      periodoEvaluacionId: 1,
      nombre: nombre,
      tipo: TipoEvaluacion.participacion,
      puntajeMaximo: 10,
      pesoEnDimension: 1,
      visibleParaPadres: true,
      activo: true,
      dimensionCodigo: CodigoDimension.ser,
      dimensionNombre: 'Ser',
    );

List<CalificacionEstudiante> _estudiantes() => [
      CalificacionEstudiante(
        matriculaId: 101,
        estudianteCodigo: 'E01',
        estudianteNombres: 'Juan',
        estudianteApellidos: 'Pérez',
      ),
      CalificacionEstudiante(
        matriculaId: 102,
        estudianteCodigo: 'E02',
        estudianteNombres: 'Ana',
        estudianteApellidos: 'Gómez',
      ),
    ];

void main() {
  testWidgets(
      'ConfigurarSerScreen inicia con 3 aspectos y permite agregar/quitar',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: ConfigurarSerScreen(materia: _materiaPrueba()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Puntualidad'), findsWidgets);
    expect(find.text('Respeto'), findsWidgets);
    expect(find.text('Responsabilidad'), findsWidgets);

    // Agregar desde chip de sugerencia
    await tester.tap(find.byKey(const ValueKey('ser_chip_Participación')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ser_aspecto_field_3')), findsOneWidget);

    // Quitar el último aspecto agregado
    await tester.tap(find.byTooltip('Quitar aspecto').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ser_aspecto_field_3')), findsNothing);
  });

  testWidgets('PlanillaSerScreen calcula promedio 5/7/8 = 6.7 y aplica base',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final aspectos = [
      _aspecto(1, 'Puntualidad'),
      _aspecto(2, 'Respeto'),
      _aspecto(3, 'Responsabilidad'),
    ];

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('scope_planilla_light'),
        overrides: [
          for (final a in aspectos)
            calificacionesEvaluacionProvider(a.id)
                .overrideWith((ref) async => _estudiantes()),
        ],
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: PlanillaSerScreen(
            materia: _materiaPrueba(),
            evaluacionesSer: aspectos,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Ingresar 5, 7 y 8 para Juan Pérez (matriculaId 101)
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('ser_input_101_1')),
        matching: find.byType(TextField),
      ),
      '5',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('ser_input_101_2')),
        matching: find.byType(TextField),
      ),
      '7',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('ser_input_101_3')),
        matching: find.byType(TextField),
      ),
      '8',
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('ser_prom_101')),
        matching: find.text('Prom: 6.7 / 10'),
      ),
      findsOneWidget,
    );

    // Aplicar nota base 10 a todos
    await tester.tap(find.byKey(const ValueKey('ser_base_10')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('ser_prom_101')),
        matching: find.text('Prom: 10 / 10'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('ser_prom_102')),
        matching: find.text('Prom: 10 / 10'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('ambas pantallas renderizan en tema oscuro sin errores',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final aspectos = [
      _aspecto(1, 'Puntualidad'),
      _aspecto(2, 'Respeto'),
      _aspecto(3, 'Responsabilidad'),
    ];

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: ConfigurarSerScreen(materia: _materiaPrueba()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('scope_planilla_dark'),
        overrides: [
          for (final a in aspectos)
            calificacionesEvaluacionProvider(a.id)
                .overrideWith((ref) async => _estudiantes()),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: PlanillaSerScreen(
            materia: _materiaPrueba(),
            evaluacionesSer: aspectos,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
