import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/models/notas_docente.dart';
import 'package:lvc_platform/providers/notas_docente_provider.dart';
import 'package:lvc_platform/screens/dashboard/docente/tareas/nueva_tarea_screen.dart';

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

List<DimensionEvaluacion> _dimensionesPrueba() => [
      DimensionEvaluacion(
        id: 1,
        nombre: 'Ser',
        codigo: CodigoDimension.ser,
        porcentajePonderacion: 10,
        orden: 1,
      ),
      DimensionEvaluacion(
        id: 2,
        nombre: 'Saber',
        codigo: CodigoDimension.sab,
        porcentajePonderacion: 40,
        orden: 2,
      ),
      DimensionEvaluacion(
        id: 3,
        nombre: 'Hacer',
        codigo: CodigoDimension.hac,
        porcentajePonderacion: 45,
        orden: 3,
      ),
      DimensionEvaluacion(
        id: 4,
        nombre: 'Autoevaluación',
        codigo: CodigoDimension.aut,
        porcentajePonderacion: 5,
        orden: 4,
      ),
    ];

Widget _wrap({
  CodigoDimension? dimensionInicial,
  Evaluacion? evaluacionExistente,
  ThemeData? theme,
}) {
  return ProviderScope(
    overrides: [
      dimensionesProvider.overrideWith((ref) async => _dimensionesPrueba()),
      temarioProvider(100).overrideWith((ref) async => const []),
    ],
    child: MaterialApp(
      theme: theme ?? ThemeData.light(useMaterial3: true),
      home: NuevaTareaScreen(
        materia: _materiaPrueba(),
        dimensionInicial: dimensionInicial,
        evaluacionExistente: evaluacionExistente,
      ),
    ),
  );
}

String _puntajeActual(WidgetTester tester) {
  final field = tester.widget<TextFormField>(
    find.byKey(const ValueKey('nueva_tarea_puntaje_field')),
  );
  return field.controller?.text ?? '';
}

Future<void> _seleccionarDimension(WidgetTester tester, String label) async {
  final dropdown = find.byKey(const ValueKey('nueva_tarea_dimension_dropdown'));
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra HACER (45%) y puntaje 45 por defecto', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nueva_tarea_dimension_dropdown')), findsOneWidget);
    expect(find.text('HACER (45%) - Práctica'), findsOneWidget);
    expect(_puntajeActual(tester), '45');
  });

  testWidgets('actualiza puntaje por defecto al cambiar dimensión',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    await _seleccionarDimension(tester, 'SABER (40%) - Teoría');
    expect(find.text('SABER (40%) - Teoría'), findsOneWidget);
    expect(_puntajeActual(tester), '40');

    await _seleccionarDimension(tester, 'SER (10%) - Valores');
    expect(find.text('SER (10%) - Valores'), findsOneWidget);
    expect(_puntajeActual(tester), '10');

    await _seleccionarDimension(tester, 'AUTO (5%) - Autoevaluación');
    expect(find.text('AUTO (5%) - Autoevaluación'), findsOneWidget);
    expect(find.byKey(const ValueKey('nueva_tarea_aut_card')), findsOneWidget);
    expect(
      find.textContaining('¿Qué aprendí en este período?'),
      findsOneWidget,
    );
    expect(find.text('Publicar Autoevaluación'), findsOneWidget);
    expect(find.text('Práctica entregable por plataforma'), findsNothing);

    await _seleccionarDimension(tester, 'SABER (40%) - Teoría');
    expect(find.text('SABER (40%) - Teoría'), findsOneWidget);
    expect(_puntajeActual(tester), '40');
  });

  testWidgets('dimensionInicial AUT pre-llena título, muestra preguntas y bloquea dimensión',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(dimensionInicial: CodigoDimension.aut));
    await tester.pumpAndSettle();

    expect(find.text('AUTO (5%) - Autoevaluación'), findsOneWidget);
    expect(find.text('Autoevaluación · 1er Trimestre'), findsOneWidget);
    expect(find.byKey(const ValueKey('nueva_tarea_aut_card')), findsOneWidget);
    expect(find.text('Publicar Autoevaluación'), findsOneWidget);
    expect(find.text('Práctica entregable por plataforma'), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    expect(
      find.text('¿Prefieres un Cuestionario Virtual con IA?'),
      findsNothing,
    );

    final dropdown = tester.widget<DropdownButtonFormField<CodigoDimension>>(
      find.byKey(const ValueKey('nueva_tarea_dimension_dropdown')),
    );
    expect(dropdown.onChanged, isNull);
  });

  testWidgets('permite editar, añadir, usar sugerencia y quitar preguntas AUT',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(dimensionInicial: CodigoDimension.aut));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('aut_pregunta_field_0')), findsOneWidget);
    expect(find.byKey(const ValueKey('aut_pregunta_field_3')), findsOneWidget);
    expect(find.byKey(const ValueKey('aut_pregunta_field_4')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('aut_pregunta_field_0')),
      '¿Qué tema dominaste mejor?',
    );
    await tester.pump();
    expect(find.text('¿Qué tema dominaste mejor?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('btn_agregar_pregunta_aut')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('aut_pregunta_field_4')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('aut_chip_0')));
    await tester.pumpAndSettle();
    final field4 = tester.widget<TextField>(
      find.byKey(const ValueKey('aut_pregunta_field_4')),
    );
    expect(
      field4.controller?.text,
      '¿Cumplí puntualmente con mis tareas y prácticas?',
    );

    await tester.tap(find.byTooltip('Quitar pregunta').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('aut_pregunta_field_4')), findsNothing);
  });

  testWidgets('modo edición de tarea precarga datos y oculta banners IA',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final existente = Evaluacion(
      id: 77,
      asignacionDocenteId: 1,
      dimensionEvaluacionId: 2,
      periodoEvaluacionId: 1,
      nombre: 'Práctica de Fracciones',
      tipo: TipoEvaluacion.tarea,
      instrucciones: 'Resolver ejercicios 1 al 10',
      puntajeMaximo: 35,
      pesoEnDimension: 1,
      visibleParaPadres: true,
      activo: true,
      dimensionCodigo: CodigoDimension.sab,
    );

    await tester.pumpWidget(_wrap(evaluacionExistente: existente));
    await tester.pumpAndSettle();

    expect(find.text('Editar Tarea'), findsOneWidget);
    expect(find.text('Práctica de Fracciones'), findsOneWidget);
    expect(find.text('Resolver ejercicios 1 al 10'), findsOneWidget);
    expect(_puntajeActual(tester), '35');
    expect(find.text('Guardar Cambios'), findsOneWidget);
    expect(
      find.text('¿Prefieres un Cuestionario Virtual con IA?'),
      findsNothing,
    );
  });

  testWidgets('modo edición de autoevaluación precarga preguntas y bloquea dimensión',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final autoExistente = Evaluacion(
      id: 88,
      asignacionDocenteId: 1,
      dimensionEvaluacionId: 4,
      periodoEvaluacionId: 1,
      nombre: 'Autoevaluación Especial',
      tipo: TipoEvaluacion.tarea,
      instrucciones: codificarPreguntasAutoevaluacion(const [
        '¿Fui puntual este trimestre?',
        '¿Cumplí mis compromisos?',
      ]),
      puntajeMaximo: 5,
      pesoEnDimension: 1,
      visibleParaPadres: true,
      activo: true,
      dimensionCodigo: CodigoDimension.aut,
    );

    await tester.pumpWidget(_wrap(evaluacionExistente: autoExistente));
    await tester.pumpAndSettle();

    expect(find.text('Editar Autoevaluación'), findsOneWidget);
    expect(find.text('Autoevaluación Especial'), findsOneWidget);
    expect(find.text('¿Fui puntual este trimestre?'), findsOneWidget);
    expect(find.text('¿Cumplí mis compromisos?'), findsOneWidget);
    expect(find.text('Guardar Cambios'), findsOneWidget);

    final dropdown = tester.widget<DropdownButtonFormField<CodigoDimension>>(
      find.byKey(const ValueKey('nueva_tarea_dimension_dropdown')),
    );
    expect(dropdown.onChanged, isNull);
  });

  testWidgets('respeta dimensionInicial cuando se proporciona', (tester) async {
    await tester.pumpWidget(_wrap(dimensionInicial: CodigoDimension.sab));
    await tester.pumpAndSettle();

    expect(find.text('SABER (40%) - Teoría'), findsOneWidget);
    expect(_puntajeActual(tester), '40');
  });

  testWidgets('renderiza en tema oscuro sin errores de layout', (tester) async {
    await tester.pumpWidget(_wrap(theme: ThemeData.dark(useMaterial3: true)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nueva_tarea_dimension_dropdown')), findsOneWidget);
    expect(find.byKey(const ValueKey('nueva_tarea_puntaje_field')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
