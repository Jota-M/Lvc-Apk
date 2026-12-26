import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/core/theme/app_theme.dart';
import 'package:lvc_platform/models/hijo.dart';
import 'package:lvc_platform/models/padre_asistencia.dart';
import 'package:lvc_platform/providers/padre_asistencia_provider.dart';
import 'package:lvc_platform/screens/dashboard/padre/asistencia_screen.dart';

void main() {
  final hijoDemo = Hijo(
    estudianteId: 15,
    estudianteCodigo: 'EST-015',
    nombres: 'Gracia Julie',
    apellidos: 'Mamani Rodriguez',
    grado: '1ro de Primaria',
    paralelo: 'A',
    totalMensualidades: 10,
    mensualidadesPagadas: 6,
    mensualidadesPendientes: 4,
    matriculaId: 159,
    padreFamiliaId: 28,
  );

  final resumenDemo = ResumenAsistenciaHijo(
    totalClases: 18,
    totalPresentes: 15,
    totalAusentes: 1,
    totalTardanzas: 1,
    totalJustificados: 1,
    totalFaltasParciales: 0,
    porcentajeGlobal: 94,
    porMateria: [
      ResumenPorMateria(
        asignacionId: 1,
        materiaNombre: 'Comunicación y Lenguajes',
        totalClases: 12,
        presentes: 11,
        ausentes: 0,
        tardanzas: 0,
        justificados: 1,
        faltasParciales: 0,
        porcentajeAsistencia: 100,
        enRiesgo: false,
      ),
      ResumenPorMateria(
        asignacionId: 2,
        materiaNombre: 'Matemáticas',
        totalClases: 6,
        presentes: 4,
        ausentes: 1,
        tardanzas: 1,
        justificados: 0,
        faltasParciales: 0,
        porcentajeAsistencia: 66,
        enRiesgo: true,
      ),
    ],
  );

  final historialDemo = HistorialAsistenciaResponse(
    asistencias: [
      AsistenciaHijoItem(
        id: 1,
        fecha: '2026-12-01',
        estado: 'justificado',
        horaMarcacion: '08:05',
        materiaNombre: 'Comunicación y Lenguajes',
        permisoCodigo: 'SOL-2026-000001',
        tienePermiso: true,
      ),
    ],
    paginacion: Paginacion.vacia(),
  );

  final permisosDemo = PermisosHijoResponse(
    solicitudes: [
      SolicitudPermisoHijo(
        id: 1,
        codigoSolicitud: 'SOL-2026-000001',
        fechaAusencia: '2026-12-01',
        esDiaCompleto: true,
        motivo: 'cita_medica',
        descripcion: 'Control odontológico',
        estado: 'aprobada',
        createdAt: '2026-11-30',
      ),
    ],
    paginacion: Paginacion.vacia(),
  );

  Future<void> pumpAsistencia(
    WidgetTester tester, {
    required ThemeData theme,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        key: ValueKey(theme.brightness),
        overrides: [
          resumenAsistenciaHijoProvider
              .overrideWith((ref, id) async => resumenDemo),
          historialAsistenciaHijoProvider
              .overrideWith((ref, id) async => historialDemo),
          permisosHijoProvider.overrideWith((ref, id) async => permisosDemo),
        ],
        child: MaterialApp(
          theme: theme,
          home: AsistenciaScreen(hijo: hijoDemo),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('AsistenciaScreen renders Resumen, Historial, and Permisos cleanly in light mode 360x640', (tester) async {
    await pumpAsistencia(tester, theme: AppTheme.light);

    expect(find.text('Asistencia'), findsOneWidget);
    expect(find.text('Asistencia general'), findsOneWidget);
    expect(find.text('94%'), findsOneWidget);
    expect(find.text('1 con asistencia crítica (<70%)'), findsOneWidget);
    expect(find.text('Comunicación y Lenguajes'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();
    expect(find.text('Permiso SOL-2026-000001'), findsOneWidget);

    await tester.tap(find.text('Permisos'));
    await tester.pumpAndSettle();
    expect(find.text('Cita Médica'), findsOneWidget);
    expect(find.text('Solicitar permiso'), findsOneWidget);
  });

  testWidgets('AsistenciaScreen renders cleanly in dark mode 360x640', (tester) async {
    await pumpAsistencia(tester, theme: AppTheme.dark);

    expect(find.text('Asistencia'), findsOneWidget);
    expect(find.text('Detalle por materia'), findsOneWidget);
    expect(find.text('2 materias'), findsOneWidget);
  });
}
