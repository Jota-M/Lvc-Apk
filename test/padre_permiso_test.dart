import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/models/hijo.dart';
import 'package:lvc_platform/models/padre_asistencia.dart';
import 'package:lvc_platform/providers/padre_asistencia_provider.dart';
import 'package:lvc_platform/screens/dashboard/padre/solicitar_permiso_screen.dart';

void main() {
  group('Padre permiso models', () {
    test('MateriasDiaResponse.fromJson parses normal weekday and Sunday', () {
      final weekday = MateriasDiaResponse.fromJson({
        'fecha': '2026-12-01',
        'dia_semana': 2,
        'dia_semana_nombre': 'Martes',
        'tiene_horario_publicado': true,
        'es_domingo': false,
        'mensaje': null,
        'materias': [
          {
            'asignacion_docente_id': '7',
            'materia_nombre': 'Comunicación y Lenguajes',
            'hora_inicio': '07:45',
            'hora_fin': '09:00',
            'horarios_texto': '07:45 - 08:35, 08:35 - 09:00',
            'aula': null,
            'docente_nombre': 'Laura Mendoza',
          },
          {
            'asignacion_docente_id': 1,
            'materia_nombre': 'Educación Musical',
            'hora_inicio': '09:10',
            'hora_fin': '10:35',
            'horarios_texto': '09:10 - 10:35',
            'aula': 'A-2',
            'docente_nombre': 'Jorge Aguilar',
          },
        ],
      });

      expect(weekday.sinClases, isFalse);
      expect(weekday.materias, hasLength(2));
      expect(weekday.materias.first.asignacionDocenteId, 7);
      expect(weekday.materias.first.rangoHorario, '07:45 – 09:00');
      expect(weekday.materias.first.docenteNombre, 'Laura Mendoza');

      final sunday = MateriasDiaResponse.fromJson({
        'fecha': '2026-12-06',
        'dia_semana': 7,
        'dia_semana_nombre': 'Domingo',
        'tiene_horario_publicado': true,
        'es_domingo': true,
        'mensaje': 'Los domingos no hay clases programadas.',
        'materias': [],
      });

      expect(sunday.esDomingo, isTrue);
      expect(sunday.sinClases, isTrue);
      expect(sunday.materias, isEmpty);
    });

    test('CrearPermisoDTO.toJson handles whole-day vs multi-subject', () {
      final wholeDay = CrearPermisoDTO(
        estudianteId: 18,
        fechaAusencia: '2026-12-01',
        esDiaCompleto: true,
        motivo: 'cita_medica',
      ).toJson();

      expect(wholeDay['es_dia_completo'], isTrue);
      expect(wholeDay.containsKey('asignacion_docente_ids'), isFalse);
      expect(wholeDay.containsKey('asignacion_docente_id'), isFalse);

      final multi = CrearPermisoDTO(
        estudianteId: 18,
        asignacionDocenteIds: [7, 1],
        fechaAusencia: '2026-12-01',
        esDiaCompleto: false,
        horaInicio: '07:45',
        horaFin: '10:35',
        motivo: 'cita_medica',
      ).toJson();

      expect(multi['es_dia_completo'], isFalse);
      expect(multi['asignacion_docente_ids'], [7, 1]);
      expect(multi['hora_inicio'], '07:45');
      expect(multi['hora_fin'], '10:35');
    });
  });

  testWidgets(
    'SolicitarPermisoScreen shows subject checkboxes instead of manual hours without overflow on 360x640',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final hijo = Hijo(
        estudianteId: 18,
        estudianteCodigo: 'EST-018',
        nombres: 'Lucía',
        apellidos: 'Mamani',
        grado: '1ro',
        paralelo: 'A',
        nivel: 'Primaria',
        totalMensualidades: 10,
        mensualidadesPagadas: 5,
        mensualidadesPendientes: 5,
        matriculaId: 166,
        padreFamiliaId: 1,
      );

      final mockResp = MateriasDiaResponse(
        fecha: '2026-12-01',
        diaSemana: 2,
        diaSemanaNombre: 'Martes',
        tieneHorarioPublicado: true,
        esDomingo: false,
        materias: const [
          MateriaDiaHijo(
            asignacionDocenteId: 7,
            materiaNombre: 'Comunicación y Lenguajes',
            horaInicio: '07:45',
            horaFin: '09:00',
            docenteNombre: 'Laura Mendoza',
          ),
          MateriaDiaHijo(
            asignacionDocenteId: 1,
            materiaNombre: 'Educación Musical',
            horaInicio: '09:10',
            horaFin: '10:35',
            docenteNombre: 'Jorge Aguilar',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            materiasDiaHijoProvider.overrideWith((ref, arg) async => mockResp),
          ],
          child: MaterialApp(home: SolicitarPermisoScreen(hijo: hijo)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // En modo día completo muestra chips de resumen de las materias del día
      await tester.scrollUntilVisible(
        find.textContaining('Comunicación y Lenguajes'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.textContaining('Comunicación y Lenguajes'), findsOneWidget);
      expect(find.text('Hora inicio'), findsNothing);
      expect(find.text('Hora fin'), findsNothing);

      // Al desactivar "Día completo", aparecen checkboxes por materia
      await tester.scrollUntilVisible(
        find.byType(SwitchListTile),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('¿A qué materias no asistirá?'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('¿A qué materias no asistirá?'), findsOneWidget);
      expect(find.text('Hora inicio'), findsNothing);
      expect(find.text('Hora fin'), findsNothing);

      // Seleccionar una materia actualiza el checkbox
      await tester.ensureVisible(find.text('Comunicación y Lenguajes'));
      await tester.tap(find.text('Comunicación y Lenguajes'));
      await tester.pump();
      expect(find.byIcon(Icons.check_box_rounded), findsOneWidget);
    },
  );
}
