import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/core/theme/app_theme.dart';
import 'package:lvc_platform/models/asistencia.dart';
import 'package:lvc_platform/models/boletin_item.dart';
import 'package:lvc_platform/models/estudiante_perfil.dart';
import 'package:lvc_platform/models/galeria.dart';
import 'package:lvc_platform/models/horario.dart';
import 'package:lvc_platform/models/libreta_escolar.dart';
import 'package:lvc_platform/models/materia_resumen.dart';
import 'package:lvc_platform/models/materiales.dart';
import 'package:lvc_platform/models/periodo_evaluacion.dart';
import 'package:lvc_platform/models/tarea.dart';
import 'package:lvc_platform/providers/alertas_badge_provider.dart';
import 'package:lvc_platform/providers/asistencia_provider.dart';
import 'package:lvc_platform/providers/estudiante_provider.dart';
import 'package:lvc_platform/providers/galeria_provider.dart';
import 'package:lvc_platform/providers/horario_provider.dart';
import 'package:lvc_platform/providers/materias_provider.dart';
import 'package:lvc_platform/providers/materiales_provider.dart';
import 'package:lvc_platform/providers/notas_provider.dart';
import 'package:lvc_platform/providers/tareas_provider.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/asistencia_screen.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/estudiante_shell.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/horario_screen.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/materiales_hub_screen.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/materias_screen.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/notas_screen.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/tareas_screen.dart';
import 'package:lvc_platform/screens/dashboard/estudiante/widgets/estudiante_module_ui.dart';
import 'package:lvc_platform/widgets/modulo_card.dart';
import 'package:lvc_platform/widgets/notificacion_campana.dart';

class _FakeAlertasBadgeNotifier extends AlertasBadgeNotifier {
  @override
  AlertasBadgeState build() => const AlertasBadgeState(noLeidasInstitucional: 2);

  @override
  Future<void> refrescar() async {}
}

void main() {
  final perfilDemo = EstudiantePerfil(
    estudianteId: 10,
    matriculaId: 50,
    codigoEstudiante: 'EST-010',
    nombres: 'Mateo Alejandro',
    apellidos: 'Quispe Morales',
    gradoNombre: '3ro Secundaria',
    paraleloNombre: 'A',
    nivelAcademico: 'Secundaria',
  );

  final tareasDemo = TareasResponse(
    resumen: ResumenTareas(
      total: 3,
      entregados: 1,
      pendientes: 1,
      atrasados: 1,
      ausentes: 0,
    ),
    tareas: [
      TareaEstudiante(
        evaluacionId: 1,
        evaluacionNombre: 'Práctica de Álgebra',
        tipo: 'tarea',
        fechaLimite: '2026-12-30',
        puntajeMaximo: 100,
        dimensionNombre: 'Hacer',
        dimensionCodigo: 'HAC',
        materiaNombre: 'Matemáticas',
        materiaCodigo: 'MAT',
        periodoNombre: '1er Trimestre',
        periodoEvaluacionId: 1,
        estaAusente: false,
        estadoCalculado: EstadoTarea.pendiente,
        diasRestantes: 3,
        modalidad: 'virtual',
      ),
      TareaEstudiante(
        evaluacionId: 2,
        evaluacionNombre: 'Control de Lectura',
        tipo: 'examen',
        fechaLimite: '2026-12-15',
        puntajeMaximo: 100,
        puntajeObtenido: 88,
        dimensionNombre: 'Saber',
        dimensionCodigo: 'SAB',
        materiaNombre: 'Lenguaje',
        materiaCodigo: 'LEN',
        periodoNombre: '1er Trimestre',
        periodoEvaluacionId: 1,
        estaAusente: false,
        estadoCalculado: EstadoTarea.entregado,
      ),
    ],
  );

  final resumenAsistenciaDemo = [
    ReporteAsistenciaMateria(
      asignacionId: 1,
      materiaNombre: 'Matemáticas',
      totalClases: 20,
      presentes: 18,
      ausentes: 1,
      tardanzas: 1,
      justificados: 0,
      faltasParciales: 0,
      porcentajeAsistencia: 90,
    ),
    ReporteAsistenciaMateria(
      asignacionId: 2,
      materiaNombre: 'Física',
      totalClases: 10,
      presentes: 6,
      ausentes: 4,
      tardanzas: 0,
      justificados: 0,
      faltasParciales: 0,
      porcentajeAsistencia: 60,
    ),
  ];

  final detalleAsistenciaDemo = [
    AsistenciaDetalleItem(
      id: 1,
      fecha: '2026-12-26',
      estado: 'presente',
      horaMarcacion: '07:45',
      materiaNombre: 'Matemáticas',
    ),
    AsistenciaDetalleItem(
      id: 2,
      fecha: '2026-12-25',
      estado: 'ausente',
      materiaNombre: 'Física',
    ),
  ];

  final horarioDemo = HorarioEstudiante(
    horarioId: 1,
    nombre: 'Horario 3ro A',
    dias: const {1: 'Lunes', 2: 'Martes'},
    totalCeldas: 3,
    grilla: [
      DiaHorario(
        diaNumero: 1,
        diaNombre: 'Lunes',
        bloques: [
          BloqueHorario(
            diaSemana: 1,
            bloqueNumero: 1,
            bloqueNombre: '1er Periodo',
            horaInicio: '07:30:00',
            horaFin: '08:15:00',
            esRecreo: false,
            materiaNombre: 'Matemáticas',
            materiaColor: '#0288D1',
            docenteNombres: 'Carlos',
            docenteApellidos: 'Rojas',
            aula: 'Aula 3A',
          ),
          BloqueHorario(
            diaSemana: 1,
            bloqueNumero: 2,
            bloqueNombre: 'Recreo',
            horaInicio: '08:15:00',
            horaFin: '08:30:00',
            esRecreo: true,
          ),
        ],
      ),
      DiaHorario(
        diaNumero: 2,
        diaNombre: 'Martes',
        bloques: [
          BloqueHorario(
            diaSemana: 2,
            bloqueNumero: 1,
            bloqueNombre: '1er Periodo',
            horaInicio: '07:30:00',
            horaFin: '08:15:00',
            esRecreo: false,
            materiaNombre: 'Lenguaje',
            materiaColor: '#8B5CF6',
          ),
        ],
      ),
    ],
  );

  final periodosDemo = [
    PeriodoEvaluacion(id: 1, nombre: '1er Trimestre', orden: 1),
    PeriodoEvaluacion(id: 2, nombre: '2do Trimestre', orden: 2),
  ];

  final boletinDemo = [
    BoletinItem(
      materiaNombre: 'Matemáticas',
      materiaCodigo: 'MAT',
      notaSer: 9,
      notaSaber: 34,
      notaHacer: 38,
      notaAuto: 5,
      notaFinal: 86,
      notaMinima: 51,
      aprobado: true,
      estadoPeriodo: 'cerrado',
    ),
    BoletinItem(
      materiaNombre: 'Física',
      materiaCodigo: 'FIS',
      notaSer: 6,
      notaSaber: 18,
      notaHacer: 19,
      notaAuto: 3,
      notaFinal: 46,
      notaMinima: 51,
      aprobado: false,
      estadoPeriodo: 'cerrado',
    ),
  ];

  final materiasDemo = [
    MateriaResumen(
      asignacionDocenteId: 100,
      gradoMateriaId: 200,
      materiaId: 1,
      materiaCodigo: 'MAT',
      materiaNombre: 'Matemáticas',
      materiaColor: '#0288D1',
      docenteId: 5,
      docenteNombres: 'Carlos',
      docenteApellidos: 'Rojas',
      periodoEvaluacionId: 1,
      trimestreNombre: '1er Trimestre',
      totalMateriales: 4,
      totalTemas: 10,
      temasCompletados: 6,
      progresoPromedio: 60,
      notaFinal: 86,
      aprobado: true,
      asistenciasPresentes: 18,
      asistenciasAusentes: 2,
      asistenciasTotal: 20,
    ),
  ];

  final materialesDemo = [
    MaterialItem(
      id: 1,
      titulo: 'Guía de Ecuaciones Lineales',
      descripcion: 'Ejercicios resueltos y propuestos.',
      esEnlaceExterno: false,
      requiereDescarga: true,
      esDestacado: false,
      contadorVistas: 12,
      contadorDescargas: 5,
      tipoMaterialNombre: 'PDF',
      tipoMaterialColor: '#EF4444',
      esFavorito: true,
      yaAccedido: false,
      totalComentarios: 2,
      temas: [TemaVinculado(temaId: 1, temaTitulo: 'Ecuaciones', esPrincipal: true)],
    ),
  ];

  Future<void> pumpWrapped(
    WidgetTester tester,
    Widget child, {
    required ThemeData theme,
    required List<Override> overrides,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(theme: theme, home: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('parseHexColor maneja vacíos, inválidos, cortos y alfa cero', () {
    const fallback = Color(0xFF0288D1);
    expect(parseHexColor('', fallback), fallback);
    expect(parseHexColor('#', fallback), fallback);
    expect(parseHexColor('   ', fallback), fallback);
    expect(parseHexColor(null, fallback), fallback);
    expect(parseHexColor('#0288D1', fallback), const Color(0xFF0288D1));
    expect(parseHexColor('#0af', fallback), const Color(0xFF00AAFF));
    expect(parseHexColor('#000000FF', fallback), fallback);
  });

  test('TareaEstudiante.fromJson parsea permite_entrega_archivo y entrega (plana y anidada)', () {
    final plana = TareaEstudiante.fromJson({
      'evaluacion_id': 7,
      'evaluacion_nombre': 'Práctica Física',
      'puntaje_maximo': 100,
      'dimension_nombre': 'Hacer',
      'dimension_codigo': 'HAC',
      'materia_nombre': 'Física',
      'materia_codigo': 'FIS',
      'periodo_nombre': '1er Trimestre',
      'periodo_evaluacion_id': 1,
      'esta_ausente': false,
      'estado_calculado': 'pendiente',
      'permite_entrega_archivo': true,
      'entrega_archivo_url': 'https://example.com/guia.pdf',
      'entrega_archivo_nombre': 'guia.pdf',
      'entrega_archivo_tamano': 2048,
      'comentario_estudiante': 'Adjunto mi práctica',
      'fecha_entrega': '2026-12-27',
    });
    expect(plana.permiteEntregaArchivo, isTrue);
    expect(plana.tieneEntregaArchivo, isTrue);
    expect(plana.archivosEntregados.length, 1);
    expect(plana.archivosEntregados.first.esPdf, isTrue);
    expect(plana.entregaComentario, 'Adjunto mi práctica');
    expect(plana.entregaFecha, '2026-12-27');

    final anidada = TareaEstudiante.fromJson({
      'evaluacion_id': 8,
      'evaluacion_nombre': 'Mapa Conceptual',
      'puntaje_maximo': 100,
      'dimension_nombre': 'Hacer',
      'dimension_codigo': 'HAC',
      'materia_nombre': 'Historia',
      'materia_codigo': 'HIS',
      'periodo_nombre': '1er Trimestre',
      'periodo_evaluacion_id': 1,
      'esta_ausente': false,
      'estado_calculado': 'entregado',
      'permite_entrega_archivo': 1,
      'entrega': {
        'comentario': 'Foto tomada',
        'fecha_envio': '2026-12-26',
        'archivos': [
          {'url': 'https://example.com/foto.jpg', 'nombre': 'foto.jpg', 'tamano': 4096},
        ],
      },
    });
    expect(anidada.permiteEntregaArchivo, isTrue);
    expect(anidada.tieneEntregaArchivo, isTrue);
    expect(anidada.archivosEntregados.first.esImagen, isTrue);
    expect(anidada.entregaComentario, 'Foto tomada');
    expect(anidada.entregaFecha, '2026-12-26');
  });

  for (final entry in [('claro', AppTheme.light), ('oscuro', AppTheme.dark)]) {
    final modeName = entry.$1;
    final theme = entry.$2;

    testWidgets('Tarea entregable por plataforma muestra controles de subida en modo $modeName', (
      tester,
    ) async {
      final tareaEntrega = TareaEstudiante(
        evaluacionId: 99,
        evaluacionNombre: 'Informe de Laboratorio',
        tipo: 'tarea',
        fechaLimite: '2026-12-30',
        puntajeMaximo: 100,
        dimensionNombre: 'Hacer',
        dimensionCodigo: 'HAC',
        materiaNombre: 'Matemáticas',
        materiaCodigo: 'MAT',
        periodoNombre: '1er Trimestre',
        periodoEvaluacionId: 1,
        estaAusente: false,
        estadoCalculado: EstadoTarea.pendiente,
        permiteEntregaArchivo: true,
      );

      await pumpWrapped(
        tester,
        const MateriaTareasScreen(
          materiaKey: 'mat',
          materiaNombre: 'Matemáticas',
        ),
        theme: theme,
        overrides: [
          tareasProvider.overrideWith(
            (_) async => TareasResponse(
              resumen: ResumenTareas(
                total: 1,
                entregados: 0,
                pendientes: 1,
                atrasados: 0,
                ausentes: 0,
              ),
              tareas: [tareaEntrega],
            ),
          ),
        ],
      );

      expect(find.text('Entrega en plataforma'), findsOneWidget);
      await tester.tap(find.text('Informe de Laboratorio'));
      await tester.pumpAndSettle();

      expect(find.text('ENTREGA POR PLATAFORMA'), findsOneWidget);
      expect(find.text('Cámara'), findsOneWidget);
      expect(find.text('Galería'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.text('Enviar entrega'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('EstudianteShell usa cards obsidian en modo $modeName', (
      tester,
    ) async {
      await pumpWrapped(
        tester,
        const EstudianteShell(),
        theme: theme,
        overrides: [
          estudiantePerfilProvider.overrideWith((_) async => perfilDemo),
          galeriaVigentesProvider.overrideWith((_) async => const <FotoGaleria>[]),
          alertasBadgeProvider.overrideWith(_FakeAlertasBadgeNotifier.new),
        ],
      );

      expect(find.byType(NotificacionCampana), findsOneWidget);
      expect(find.text('Hola, Mateo'), findsOneWidget);
      expect(find.text('3ro Secundaria - A'), findsOneWidget);
      final gridCards =
          tester.widgetList<ModuloCard>(find.byType(ModuloCard)).toList();
      expect(gridCards.length, greaterThanOrEqualTo(6));
      expect(gridCards.every((c) => c.style == ModuloCardStyle.obsidian), isTrue);

      await tester.scrollUntilVisible(
        find.text('Avisos'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Avisos'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Avisos'),
          matching: find.byType(Center),
        ),
        findsWidgets,
      );
      final allCards =
          tester.widgetList<ModuloCard>(find.byType(ModuloCard)).toList();
      expect(allCards.length, 7);
      expect(allCards.every((c) => c.style == ModuloCardStyle.obsidian), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TareasScreen selecciona materia antes de listar tareas en modo $modeName', (
      tester,
    ) async {
      await pumpWrapped(
        tester,
        const TareasScreen(),
        theme: theme,
        overrides: [
          tareasProvider.overrideWith((_) async => tareasDemo),
          misMateriasProvider.overrideWith((_) async => materiasDemo),
        ],
      );

      expect(find.byType(PadreModuleTopBar), findsOneWidget);
      expect(find.text('Mis Tareas'), findsOneWidget);
      expect(find.text('Selecciona una materia'), findsOneWidget);
      expect(find.text('Matemáticas'), findsOneWidget);
      expect(find.text('Lenguaje'), findsOneWidget);
      expect(find.text('Práctica de Álgebra'), findsNothing);
      expect(find.text('Control de Lectura'), findsNothing);

      await tester.tap(find.text('Matemáticas'));
      await tester.pumpAndSettle();

      expect(find.text('Práctica de Álgebra'), findsOneWidget);
      expect(find.text('Rendir Examen Virtual'), findsOneWidget);
      expect(find.text('Control de Lectura'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AsistenciaScreen renderiza tabs segmentados en modo $modeName', (
      tester,
    ) async {
      await pumpWrapped(
        tester,
        const AsistenciaScreen(),
        theme: theme,
        overrides: [
          asistenciaResumenProvider.overrideWith((_) async => resumenAsistenciaDemo),
          asistenciaDetalleProvider.overrideWith((_) async => detalleAsistenciaDemo),
        ],
      );

      expect(find.byType(PadreModuleTopBar), findsOneWidget);
      expect(find.byType(EstudianteSegmentedTabBar), findsOneWidget);
      expect(find.text('Asistencia general'), findsOneWidget);
      expect(find.text('Matemáticas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HorarioScreen renderiza pills y bloques en modo $modeName', (
      tester,
    ) async {
      await pumpWrapped(
        tester,
        const HorarioScreen(),
        theme: theme,
        overrides: [
          horarioProvider.overrideWith((_) async => horarioDemo),
        ],
      );

      expect(find.byType(PadreModuleTopBar), findsOneWidget);
      expect(find.text('Mi Horario'), findsOneWidget);
      expect(find.text('2 clases/sem'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('NotasScreen muestra Libreta Escolar y Ver en detalle estilo Padre en modo $modeName', (
      tester,
    ) async {
      final libretaDemo = LibretaEscolarData(
        nivelTipo: 'secundaria',
        gestion: '2026',
        turno: 'Mañana',
        codigoRude: 'EST-010',
        nombreCompleto: 'Mateo Alejandro Quispe Morales',
        anioEscolaridad: '3ro Secundaria A',
        camposAgrupados: const [
          CampoLibretaGrupo(
            key: 'ciencia',
            titulo: 'CIENCIA TECNOLOGÍA Y PRODUCCIÓN',
            orden: 1,
            materias: [
              MateriaLibretaItem(
                nombre: 'Matemáticas',
                codigo: 'MAT',
                ordenOficial: 1,
                t1: 86,
                t2: 0,
                t3: 0,
                tiene1: true,
                tiene2: false,
                tiene3: false,
                tieneTodos: false,
                notaMinima: 51,
                promedioNumeral: 86,
                promedioLiteral: 'OCHENTA Y SEIS',
              ),
            ],
          ),
        ],
        resumen: const LibretaResumen(
          trimestresPublicados: 1,
          totalMaterias: 1,
          trimestresConNota: 1,
          promedioActual: 86,
          aprobadas: 1,
          reprobadas: 0,
          sinNota: 0,
        ),
      );

      await pumpWrapped(
        tester,
        const NotasScreen(),
        theme: theme,
        overrides: [
          estudiantePerfilProvider.overrideWith((_) async => perfilDemo),
          libretaEstudianteProvider.overrideWith((_) async => libretaDemo),
          periodosEvaluacionProvider.overrideWith((_) async => periodosDemo),
          boletinDetalleEstudianteProvider(1)
              .overrideWith((_) async => boletinDemo),
          calificacionesDetalleEstudianteProvider(1).overrideWith(
            (_) async => const <CalificacionEvaluacionPadre>[
              CalificacionEvaluacionPadre(
                evaluacionId: 501,
                matriculaId: 50,
                puntajeObtenido: 40,
                puntajeMaximo: 45,
                evaluacionNombre: 'Práctica en curso',
                evaluacionTipo: 'practica',
                dimensionNombre: 'Hacer',
                dimensionCodigo: 'HAC',
                materiaCodigo: 'MAT',
                materiaNombre: 'Matemáticas',
                visibleParaPadres: true,
              ),
            ],
          ),
        ],
      );

      expect(find.byType(PadreModuleTopBar), findsOneWidget);
      expect(find.text('Notas y Boletín'), findsOneWidget);
      expect(find.text('Libreta Escolar Electrónica'), findsOneWidget);
      expect(find.text('Matemáticas'), findsOneWidget);
      expect(find.text('Descargar PDF'), findsNothing);

      await tester.tap(find.text('Ver en detalle'));
      await tester.pumpAndSettle();

      expect(find.text('APROBADAS'), findsOneWidget);
      expect(find.text('REPROBADAS'), findsOneWidget);
      expect(find.text('SIN NOTA'), findsOneWidget);
      expect(find.text('PROMEDIO'), findsOneWidget);
      expect(find.text('1er Trimestre'), findsOneWidget);
      expect(find.text('Matemáticas'), findsOneWidget);

      await tester.tap(find.text('Matemáticas'));
      await tester.pumpAndSettle();
      expect(find.text('Práctica en curso'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MateriasScreen renderiza cards en modo $modeName', (
      tester,
    ) async {
      await pumpWrapped(
        tester,
        const MateriasScreen(),
        theme: theme,
        overrides: [
          misMateriasProvider.overrideWith((_) async => materiasDemo),
        ],
      );

      expect(find.byType(PadreModuleTopBar), findsOneWidget);
      expect(find.text('Mis Materias'), findsOneWidget);
      expect(find.text('Matemáticas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MaterialesHubScreen selecciona materia antes de listar materiales en modo $modeName', (
      tester,
    ) async {
      await pumpWrapped(
        tester,
        const MaterialesHubScreen(),
        theme: theme,
        overrides: [
          misMateriasProvider.overrideWith((_) async => materiasDemo),
          materialesProvider((asignacionDocenteId: 100, temaId: null))
              .overrideWith((_) async => materialesDemo),
        ],
      );

      expect(find.byType(PadreModuleTopBar), findsOneWidget);
      expect(find.text('Materiales'), findsOneWidget);
      expect(find.text('Selecciona una materia'), findsOneWidget);
      expect(find.byType(EstudianteSegmentedTabBar), findsNothing);
      expect(find.text('Matemáticas'), findsOneWidget);
      expect(find.text('Guía de Ecuaciones Lineales'), findsNothing);

      await tester.tap(find.text('Matemáticas'));
      await tester.pumpAndSettle();

      expect(find.byType(EstudianteSegmentedTabBar), findsNothing);
      expect(find.text('Guía de Ecuaciones Lineales'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
