import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/models/notas_docente.dart';
import 'package:lvc_platform/providers/notas_docente_provider.dart';
import 'package:lvc_platform/screens/dashboard/docente/tareas/docente_materia_tareas_screen.dart';

MateriaDocenteNotas _trimestre({
  required int periodoId,
  required String nombre,
  int totalEvaluaciones = 0,
  int ser = 0,
  int sab = 0,
  int hac = 0,
}) =>
    MateriaDocenteNotas(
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
      periodoEvaluacionId: periodoId,
      trimestreNombre: nombre,
      totalEstudiantes: 25,
      totalEvaluaciones: totalEvaluaciones,
      evaluacionesSer: ser,
      evaluacionesSaber: sab,
      evaluacionesHacer: hac,
      calificacionesRegistradas: 0,
      estudiantesConNotaFinal: 0,
      aprobados: 0,
      reprobados: 0,
    );

Evaluacion _ev({
  required int id,
  required int periodoId,
  required String nombre,
  required CodigoDimension dim,
  TipoEvaluacion tipo = TipoEvaluacion.tarea,
  double puntaje = 45,
}) =>
    Evaluacion(
      id: id,
      asignacionDocenteId: 1,
      dimensionEvaluacionId: 1,
      periodoEvaluacionId: periodoId,
      nombre: nombre,
      tipo: tipo,
      puntajeMaximo: puntaje,
      pesoEnDimension: 1,
      visibleParaPadres: true,
      activo: true,
      dimensionCodigo: dim,
      dimensionNombre: dimensionesConfig[dim]!.label,
    );

List<Evaluacion> _evaluacionesDesordenadas(int periodoId) => [
      // Intencionalmente desordenadas: HAC, AUT, SAB, SER
      _ev(
        id: 1,
        periodoId: periodoId,
        nombre: 'Práctica de Hacer',
        dim: CodigoDimension.hac,
        puntaje: 45,
      ),
      _ev(
        id: 2,
        periodoId: periodoId,
        nombre: 'Tarea de Autoevaluación',
        dim: CodigoDimension.aut,
        puntaje: 5,
      ),
      _ev(
        id: 3,
        periodoId: periodoId,
        nombre: 'Tarea de Saber',
        dim: CodigoDimension.sab,
        puntaje: 40,
      ),
      _ev(
        id: 4,
        periodoId: periodoId,
        nombre: 'Actividad de Ser',
        dim: CodigoDimension.ser,
        puntaje: 10,
      ),
    ];

Widget _wrap({
  required List<MateriaDocenteNotas> trimestres,
  ThemeData? theme,
}) {
  return ProviderScope(
    overrides: [
      for (final t in trimestres)
        evaluacionesProvider((
          asignacionId: t.asignacionId,
          periodoEvaluacionId: t.periodoEvaluacionId,
        )).overrideWith(
          (ref) async => _evaluacionesDesordenadas(t.periodoEvaluacionId!),
        ),
    ],
    child: MaterialApp(
      theme: theme ?? ThemeData.light(useMaterial3: true),
      home: DocenteMateriaTareasScreen(
        materia: trimestres.first,
        trimestres: trimestres,
      ),
    ),
  );
}

void main() {
  final tresTrimestres = [
    _trimestre(
      periodoId: 1,
      nombre: '1er Trimestre',
      totalEvaluaciones: 4,
      ser: 1,
      sab: 1,
      hac: 1,
    ),
    _trimestre(
      periodoId: 2,
      nombre: '2do Trimestre',
      totalEvaluaciones: 4,
      ser: 1,
      sab: 1,
      hac: 1,
    ),
    _trimestre(
      periodoId: 3,
      nombre: '3er Trimestre',
      totalEvaluaciones: 0,
    ),
  ];

  testWidgets('muestra botones de trimestres antes de las tareas',
      (tester) async {
    await tester.pumpWidget(_wrap(trimestres: tresTrimestres));
    await tester.pumpAndSettle();

    expect(find.text('Selecciona un trimestre'), findsOneWidget);
    expect(find.byKey(const ValueKey('trimestre_btn_1')), findsOneWidget);
    expect(find.byKey(const ValueKey('trimestre_btn_2')), findsOneWidget);
    expect(find.byKey(const ValueKey('trimestre_btn_3')), findsOneWidget);
    expect(find.text('Nueva Tarea'), findsNothing);
    expect(find.text('Práctica de Hacer'), findsNothing);
  });

  testWidgets('al elegir trimestre ordena tareas por Ser, Saber, Hacer, Auto',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(trimestres: tresTrimestres));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('trimestre_btn_2')));
    await tester.pumpAndSettle();

    expect(find.textContaining('2do Trimestre'), findsOneWidget);

    final ySer = tester.getTopLeft(find.text('Ser (10%)')).dy;
    final ySab = tester.getTopLeft(find.text('Saber (40%)')).dy;
    final yHac = tester.getTopLeft(find.text('Hacer (45%)')).dy;
    final yAut = tester.getTopLeft(find.text('Autoevaluación (5%)')).dy;

    expect(ySer, lessThan(ySab));
    expect(ySab, lessThan(yHac));
    expect(yHac, lessThan(yAut));
  });

  testWidgets('filtra tareas por dimensión con las píldoras', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(trimestres: tresTrimestres));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('trimestre_btn_2')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('filtro_dim_SAB')));
    await tester.pumpAndSettle();

    expect(find.text('Tarea de Saber'), findsOneWidget);
    expect(find.text('Actividad de Ser'), findsNothing);
    expect(find.text('Práctica de Hacer'), findsNothing);
    expect(find.text('Tarea de Autoevaluación'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('filtro_dim_TODAS')));
    await tester.pumpAndSettle();

    expect(find.text('Actividad de Ser'), findsOneWidget);
    expect(find.text('Tarea de Saber'), findsOneWidget);
    expect(find.text('Práctica de Hacer'), findsOneWidget);
    expect(find.text('Tarea de Autoevaluación'), findsOneWidget);
  });

  testWidgets('con un solo trimestre va directo a las tareas agrupadas',
      (tester) async {
    final soloUno = [
      _trimestre(periodoId: 1, nombre: '1er Trimestre', totalEvaluaciones: 4),
    ];
    await tester.pumpWidget(_wrap(trimestres: soloUno));
    await tester.pumpAndSettle();

    expect(find.text('Selecciona un trimestre'), findsNothing);
    expect(find.text('Ser (10%)'), findsOneWidget);
    expect(find.text('Saber (40%)'), findsOneWidget);
  });

  testWidgets('muestra tarjeta rápida de autoevaluación si no existe aún',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sinAuto = [
      _ev(
        id: 1,
        periodoId: 2,
        nombre: 'Práctica de Hacer',
        dim: CodigoDimension.hac,
        puntaje: 45,
      ),
      _ev(
        id: 2,
        periodoId: 2,
        nombre: 'Tarea de Saber',
        dim: CodigoDimension.sab,
        puntaje: 40,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          evaluacionesProvider((
            asignacionId: 1,
            periodoEvaluacionId: 2,
          )).overrideWith((ref) async => sinAuto),
        ],
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: DocenteMateriaTareasScreen(
            materia: _trimestre(periodoId: 2, nombre: '2do Trimestre'),
            trimestres: [_trimestre(periodoId: 2, nombre: '2do Trimestre')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('card_autoevaluacion_rapida')),
      findsOneWidget,
    );
    expect(
      find.text('Habilitar Autoevaluación (1 toque)'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('filtro_dim_AUT')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('card_autoevaluacion_rapida')),
      findsOneWidget,
    );
  });

  testWidgets('muestra tarjeta rápida del SER si está vacío y planilla si tiene aspectos',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sinSer = [
      _ev(
        id: 1,
        periodoId: 2,
        nombre: 'Práctica de Hacer',
        dim: CodigoDimension.hac,
        puntaje: 45,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          evaluacionesProvider((
            asignacionId: 1,
            periodoEvaluacionId: 2,
          )).overrideWith((ref) async => sinSer),
        ],
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: DocenteMateriaTareasScreen(
            materia: _trimestre(periodoId: 2, nombre: '2do Trimestre'),
            trimestres: [_trimestre(periodoId: 2, nombre: '2do Trimestre')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('card_ser_rapida')), findsOneWidget);

    final conSer = [
      _ev(
        id: 10,
        periodoId: 2,
        nombre: 'Puntualidad',
        dim: CodigoDimension.ser,
        tipo: TipoEvaluacion.participacion,
        puntaje: 10,
      ),
      _ev(
        id: 11,
        periodoId: 2,
        nombre: 'Respeto',
        dim: CodigoDimension.ser,
        tipo: TipoEvaluacion.participacion,
        puntaje: 10,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('scope_con_ser'),
        overrides: [
          evaluacionesProvider((
            asignacionId: 1,
            periodoEvaluacionId: 2,
          )).overrideWith((ref) async => conSer),
        ],
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: DocenteMateriaTareasScreen(
            materia: _trimestre(periodoId: 2, nombre: '2do Trimestre'),
            trimestres: [_trimestre(periodoId: 2, nombre: '2do Trimestre')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('btn_calificar_ser_planilla')),
      findsOneWidget,
    );
    expect(find.text('Puntualidad'), findsOneWidget);
    expect(find.text('Respeto'), findsOneWidget);
  });

  testWidgets('menú en tarjeta ofrece Editar y Eliminar con confirmación',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final lista = [
      _ev(
        id: 42,
        periodoId: 2,
        nombre: 'Práctica Editable',
        dim: CodigoDimension.hac,
        puntaje: 45,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          evaluacionesProvider((
            asignacionId: 1,
            periodoEvaluacionId: 2,
          )).overrideWith((ref) async => lista),
        ],
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: DocenteMateriaTareasScreen(
            materia: _trimestre(periodoId: 2, nombre: '2do Trimestre'),
            trimestres: [_trimestre(periodoId: 2, nombre: '2do Trimestre')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final menuBtn = find.byKey(const ValueKey('tarea_menu_42'));
    expect(menuBtn, findsOneWidget);
    await tester.tap(menuBtn);
    await tester.pumpAndSettle();

    expect(find.text('Editar'), findsOneWidget);
    expect(find.text('Eliminar'), findsOneWidget);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar práctica'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });

  testWidgets('renderiza en tema oscuro sin errores', (tester) async {
    await tester.pumpWidget(
      _wrap(
        trimestres: tresTrimestres,
        theme: ThemeData.dark(useMaterial3: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('trimestre_btn_1')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
