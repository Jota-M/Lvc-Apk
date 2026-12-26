import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/models/asistencia_docente.dart';
import 'package:lvc_platform/providers/asistencia_docente_provider.dart';
import 'package:lvc_platform/screens/dashboard/docente/asistencia/asistencia_screen.dart';

void main() {
  group('AsistenciaDocente models', () {
    test('EstudianteDia.fromJson parses approved permission metadata', () {
      final est = EstudianteDia.fromJson({
        'id': null,
        'estado': 'justificado',
        'hora_marcacion': null,
        'observaciones': null,
        'solicitud_permiso_id': 42,
        'justificacion': 'Permiso aprobado: cita_medica',
        'tiene_permiso_aprobado': true,
        'permiso_id': 42,
        'permiso_codigo': 'SOL-2026-000042',
        'permiso_motivo': 'cita_medica',
        'permiso_es_dia_completo': true,
        'permiso_hora_inicio': null,
        'permiso_hora_fin': null,
        'permiso_descripcion': 'Control odontológico',
        'matricula_id': '101',
        'estudiante_id': '202',
        'estudiante_codigo': 'EST-001',
        'estudiante_nombres': 'Lucía',
        'estudiante_apellidos': 'Quispe',
        'estudiante_foto': null,
      });

      expect(est.estado, EstadoAsistencia.justificado);
      expect(est.tienePermisoAprobado, isTrue);
      expect(est.solicitudPermisoId, 42);
      expect(est.permisoId, 42);
      expect(est.permisoCodigo, 'SOL-2026-000042');
      expect(est.permisoMotivo, 'cita_medica');
      expect(est.justificacion, 'Permiso aprobado: cita_medica');
      expect(est.permisoEsDiaCompleto, isTrue);
      expect(est.matriculaId, 101);
      expect(est.estudianteId, 202);
    });

    test('ListaDiaResponse.fromJson parses schedule metadata', () {
      final res = ListaDiaResponse.fromJson({
        'lista': [],
        'total': 0,
        'ya_marcados': 0,
        'pendientes': 0,
        'tiene_clase_programada': false,
        'mensaje_horario': 'No hay clase este día',
        'dias_permitidos': ['Lunes', 'Miércoles'],
        'horarios_dia': '08:00 - 09:30',
        'aula_dia': 'B-12',
      });

      expect(res.tieneClaseProgramada, isFalse);
      expect(res.mensajeHorario, 'No hay clase este día');
      expect(res.diasPermitidos, ['Lunes', 'Miércoles']);
      expect(res.horariosDia, '08:00 - 09:30');
      expect(res.aulaDia, 'B-12');
    });

    test('AsignacionDocente.fromJson parses schedule fields', () {
      final asig = AsignacionDocente.fromJson({
        'asignacion_id': '12',
        'es_titular': true,
        'materia_id': 3,
        'materia_nombre': 'Matemática',
        'materia_codigo': 'MAT',
        'grado_id': 1,
        'grado_nombre': '1ro',
        'nivel_nombre': 'Primaria',
        'grado_materia_id': 5,
        'paralelo_id': 2,
        'paralelo_nombre': 'A',
        'turno_nombre': 'Mañana',
        'periodo_academico_id': 2,
        'periodo_evaluacion_id': 1,
        'periodo_nombre': '2026',
        'total_estudiantes': 25,
        'total_marcados': 0,
        'total_pendientes': 25,
        'presentes': 0,
        'ausentes': 0,
        'tardanzas': 0,
        'justificados': 0,
        'faltas_parciales': 0,
        'asistencia_completa': false,
        'tiene_clase_hoy': true,
        'horarios_dia': '08:00 - 09:30',
        'aula_dia': 'B-4',
        'dias_texto': 'Lun, Mié',
      });

      expect(asig.tieneClaseHoy, isTrue);
      expect(asig.horariosDia, '08:00 - 09:30');
      expect(asig.aulaDia, 'B-4');
      expect(asig.diasTexto, 'Lun, Mié');
    });

    test('RegistroMasivoItem.toJson includes solicitud_permiso_id and justificacion', () {
      final item = RegistroMasivoItem(
        matriculaId: 101,
        estado: EstadoAsistencia.justificado,
        solicitudPermisoId: 42,
        justificacion: 'Permiso aprobado: cita_medica',
        observaciones: 'Respaldo médico',
      );

      final json = item.toJson();
      expect(json['matricula_id'], 101);
      expect(json['estado'], 'justificado');
      expect(json['solicitud_permiso_id'], 42);
      expect(json['justificacion'], 'Permiso aprobado: cita_medica');
      expect(json['observaciones'], 'Respaldo médico');
    });
  });

  group('ListaDiaNotifier', () {
    EstudianteDia crearEstudiante({
      required int matriculaId,
      required String nombres,
      bool conPermiso = false,
      int? permisoId,
      String? justificacion,
    }) {
      return EstudianteDia(
        matriculaId: matriculaId,
        estudianteId: matriculaId + 1000,
        estudianteCodigo: 'EST-$matriculaId',
        estudianteNombres: nombres,
        estudianteApellidos: 'Test',
        estado: conPermiso ? EstadoAsistencia.justificado : null,
        tienePermisoAprobado: conPermiso,
        permisoId: permisoId,
        solicitudPermisoId: permisoId,
        justificacion: justificacion,
      );
    }

    test('marcarTodos preserves students with approved permission as justificado', () {
      final notifier = ListaDiaNotifier();
      final conPermiso = crearEstudiante(
        matriculaId: 1,
        nombres: 'Ana',
        conPermiso: true,
        permisoId: 77,
        justificacion: 'Permiso aprobado: enfermedad',
      );
      final sinPermiso = crearEstudiante(
        matriculaId: 2,
        nombres: 'Bruno',
      );

      notifier.state = ListaDiaState(
        lista: [conPermiso, sinPermiso],
        marcaciones: {
          1: RegistroMasivoItem(
            matriculaId: 1,
            estado: EstadoAsistencia.justificado,
            solicitudPermisoId: 77,
            justificacion: 'Permiso aprobado: enfermedad',
          ),
        },
      );

      notifier.marcarTodos(EstadoAsistencia.presente);

      final m1 = notifier.state.marcaciones[1]!;
      final m2 = notifier.state.marcaciones[2]!;

      expect(m1.estado, EstadoAsistencia.justificado);
      expect(m1.solicitudPermisoId, 77);
      expect(m1.justificacion, 'Permiso aprobado: enfermedad');
      expect(m2.estado, EstadoAsistencia.presente);
      expect(m2.solicitudPermisoId, isNull);
    });

    test('manual marcar can explicitly override student with permission', () {
      final notifier = ListaDiaNotifier();
      final conPermiso = crearEstudiante(
        matriculaId: 1,
        nombres: 'Ana',
        conPermiso: true,
        permisoId: 77,
        justificacion: 'Permiso aprobado: enfermedad',
      );

      notifier.state = ListaDiaState(
        lista: [conPermiso],
        marcaciones: {
          1: RegistroMasivoItem(
            matriculaId: 1,
            estado: EstadoAsistencia.justificado,
            solicitudPermisoId: 77,
            justificacion: 'Permiso aprobado: enfermedad',
          ),
        },
      );

      notifier.marcar(1, estado: EstadoAsistencia.presente);

      final m1 = notifier.state.marcaciones[1]!;
      expect(m1.estado, EstadoAsistencia.presente);
      expect(m1.solicitudPermisoId, isNull);
      expect(m1.justificacion, isNull);
    });
  });

  group('AsistenciaScreen day filter', () {
    testWidgets('shows scheduled classes by default', (tester) async {
      final asig = AsignacionDocente(
        asignacionId: 1,
        esTitular: true,
        materiaId: 3,
        materiaNombre: 'Física',
        materiaCodigo: 'FIS',
        gradoId: 1,
        gradoNombre: '5to',
        nivelNombre: 'Secundaria',
        gradoMateriaId: 5,
        paraleloId: 2,
        paraleloNombre: 'A',
        turnoNombre: 'Mañana',
        periodoAcademicoId: 2,
        periodoEvaluacionId: 1,
        periodoNombre: '2026',
        totalEstudiantes: 20,
        totalMarcados: 0,
        totalPendientes: 20,
        presentes: 0,
        ausentes: 0,
        tardanzas: 0,
        justificados: 0,
        faltasParciales: 0,
        asistenciaCompleta: false,
        tieneClaseHoy: true,
        horariosDia: '09:10 - 10:35',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fechaAsistenciaProvider.overrideWith((ref) => '2026-12-01'),
            misAsignacionesProvider.overrideWith((ref, fecha) async => [asig]),
          ],
          child: const MaterialApp(home: AsistenciaScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Clases del día'), findsOneWidget);
      expect(find.text('Todas'), findsOneWidget);
      expect(find.text('Física'), findsOneWidget);
      expect(find.text('09:10 - 10:35'), findsOneWidget);
    });

    testWidgets('shows friendly empty state when day has no classes', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fechaAsistenciaProvider.overrideWith((ref) => '2026-12-06'),
            misAsignacionesProvider.overrideWith((ref, fecha) async => const []),
          ],
          child: const MaterialApp(home: AsistenciaScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('No tenés clases programadas para esta fecha'), findsOneWidget);
      expect(find.text('Ver todas mis materias'), findsOneWidget);
    });
  });
}
