import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/core/theme/app_theme.dart';
import 'package:lvc_platform/models/boletin_item.dart';
import 'package:lvc_platform/models/cuota_transporte.dart';
import 'package:lvc_platform/models/hijo.dart';
import 'package:lvc_platform/models/hijo_transporte.dart';
import 'package:lvc_platform/models/libreta_escolar.dart';
import 'package:lvc_platform/models/mensualidad.dart';
import 'package:lvc_platform/models/notificacion_bandeja.dart';
import 'package:lvc_platform/models/padre_tareas.dart';
import 'package:lvc_platform/models/periodo_evaluacion.dart';
import 'package:lvc_platform/models/seguimiento.dart';
import 'package:lvc_platform/providers/hijos_provider.dart';
import 'package:lvc_platform/providers/mensualidades_provider.dart';
import 'package:lvc_platform/providers/notificacion_provider.dart';
import 'package:lvc_platform/providers/padre_notas_provider.dart';
import 'package:lvc_platform/providers/padre_tareas_provider.dart';
import 'package:lvc_platform/providers/seguimiento_provider.dart';
import 'package:lvc_platform/providers/transporte_provider.dart';
import 'package:lvc_platform/screens/dashboard/padre/alertas_screen.dart';
import 'package:lvc_platform/screens/dashboard/padre/cuotas_transporte_screen.dart';
import 'package:lvc_platform/screens/dashboard/padre/mensualidades_screen.dart';
import 'package:lvc_platform/screens/dashboard/padre/notas_screen.dart';
import 'package:lvc_platform/screens/dashboard/padre/seguimiento_screen.dart';
import 'package:lvc_platform/screens/dashboard/padre/tareas_screen.dart';

class _FakeBandejaNotifier extends BandejaNotifier {
  _FakeBandejaNotifier(this._initial);
  final BandejaState _initial;

  @override
  BandejaState build() => _initial;

  @override
  Future<void> refrescar() async {}

  @override
  Future<void> marcarTodasLeidas() async {
    state = state.copyWith(
      noLeidas: 0,
      notificaciones:
          state.notificaciones.map((n) => n.copyWith(leido: true)).toList(),
    );
  }
}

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
    periodoAcademicoId: 4,
    padreFamiliaId: 28,
  );

  final hijoTransporteDemo = HijoTransporte(
    estudianteId: 15,
    estudianteCodigo: 'EST-015',
    nombres: 'Gracia Julie',
    apellidos: 'Mamani Rodriguez',
    asignacionId: 7,
    costoMensual: 180,
    rutaNombre: 'Ruta Norte',
    paradaNombre: 'Plaza Principal',
    totalCuotas: 10,
    cuotasPagadas: 5,
    cuotasPendientes: 5,
  );

  final periodosDemo = [
    PeriodoEvaluacion(id: 1, nombre: '1er Trimestre', orden: 1),
    PeriodoEvaluacion(id: 2, nombre: '2do Trimestre', orden: 2),
  ];

  final tareasDemo = TareasHijoResponse(
    resumen: ResumenTareas(
      total: 3,
      entregados: 1,
      pendientes: 1,
      atrasados: 1,
      ausentes: 0,
    ),
    tareas: [
      TareaHijo(
        evaluacionId: 101,
        evaluacionNombre: 'Práctica de Fracciones y Decimales',
        tipo: 'practica',
        descripcion: 'Resolver los ejercicios 1 al 10 del cuadernillo.',
        fechaLimite: '2026-12-28',
        puntajeMaximo: 100,
        pesoEnDimension: 1,
        dimensionId: 1,
        dimensionNombre: 'Hacer',
        porcentajePonderacion: 40,
        materiaNombre: 'Matemáticas',
        materiaCodigo: 'MAT',
        periodoNombre: '1er Trimestre',
        periodoEvaluacionId: 1,
        periodoOrden: 1,
        estadoCalculado: EstadoTarea.pendiente,
        diasRestantes: 2,
      ),
      TareaHijo(
        evaluacionId: 102,
        evaluacionNombre: 'Ensayo de Lectura Comprensiva',
        tipo: 'tarea',
        fechaLimite: '2026-12-20',
        puntajeMaximo: 100,
        pesoEnDimension: 1,
        dimensionId: 2,
        dimensionNombre: 'Saber',
        porcentajePonderacion: 45,
        materiaNombre: 'Comunicación y Lenguajes',
        materiaCodigo: 'COM',
        periodoNombre: '1er Trimestre',
        periodoEvaluacionId: 1,
        periodoOrden: 1,
        notaSobre100: 92,
        estadoCalculado: EstadoTarea.entregado,
        diasRestantes: -6,
      ),
    ],
  );

  final mensualidadesDemo = [
    Mensualidad(
      mensualidadId: 1,
      numeroCuota: 1,
      mesCorrespondiente: 'Febrero',
      fechaVencimiento: DateTime(2026, 2, 10),
      montoFinal: 350,
      estado: 'pagado',
      tieneQrActivo: false,
      pagoId: 10,
      fechaPago: DateTime(2026, 2, 8),
      montoPagado: 350,
    ),
    Mensualidad(
      mensualidadId: 2,
      numeroCuota: 2,
      mesCorrespondiente: 'Marzo',
      fechaVencimiento: DateTime(2026, 3, 10),
      montoFinal: 350,
      estado: 'vencido',
      tieneQrActivo: false,
    ),
    Mensualidad(
      mensualidadId: 3,
      numeroCuota: 3,
      mesCorrespondiente: 'Abril',
      fechaVencimiento: DateTime(2026, 4, 10),
      montoFinal: 350,
      estado: 'pendiente',
      tieneQrActivo: false,
    ),
  ];

  final cuotasTransporteDemo = [
    CuotaTransporte(
      pagoId: 1,
      codigoPago: 'TR-001',
      mesCorrespondiente: 'Febrero',
      fechaVencimiento: DateTime(2026, 2, 10),
      montoOriginal: 180,
      montoRecargo: 0,
      montoFinal: 180,
      estado: 'pagado',
      tieneQrActivo: false,
    ),
    CuotaTransporte(
      pagoId: 2,
      codigoPago: 'TR-002',
      mesCorrespondiente: 'Marzo',
      fechaVencimiento: DateTime(2026, 3, 10),
      montoOriginal: 180,
      montoRecargo: 10,
      montoFinal: 190,
      estado: 'vencido',
      tieneQrActivo: false,
    ),
    CuotaTransporte(
      pagoId: 3,
      codigoPago: 'TR-003',
      mesCorrespondiente: 'Abril',
      fechaVencimiento: DateTime(2026, 4, 10),
      montoOriginal: 180,
      montoRecargo: 0,
      montoFinal: 180,
      estado: 'pendiente',
      tieneQrActivo: false,
    ),
  ];

  final observacionesDemo = ObservacionesHijoResponse(
    total: 2,
    noLeidas: 1,
    observaciones: [
      ObservacionHijo(
        id: 1,
        codigoObservacion: 'OBS-001',
        fechaOcurrencia: DateTime(2026, 12, 20),
        nivelRelevancia: NivelRelevancia.urgente,
        descripcion: 'Se solicita reunión con dirección para revisar avances.',
        fechaPublicacion: DateTime(2026, 12, 20),
        categoriaNombre: 'Conducta',
        categoriaColor: '#DC2626',
        materiaNombre: 'Matemáticas',
        docenteNombre: 'Prof. Laura Mendoza',
        yaLeido: false,
      ),
      ObservacionHijo(
        id: 2,
        codigoObservacion: 'OBS-002',
        fechaOcurrencia: DateTime(2026, 12, 15),
        nivelRelevancia: NivelRelevancia.informativo,
        descripcion: 'Excelente participación durante la feria de ciencias.',
        fechaPublicacion: DateTime(2026, 12, 15),
        categoriaNombre: 'Felicitación',
        categoriaColor: '#2563EB',
        docenteNombre: 'Prof. Carlos Quispe',
        yaLeido: true,
        fechaLectura: DateTime(2026, 12, 16),
      ),
    ],
  );

  final bandejaDemo = BandejaState(
    noLeidas: 1,
    isLoading: false,
    notificaciones: [
      NotificacionBandeja(
        destinatarioId: 1,
        leido: false,
        recibidoEn: DateTime.now().subtract(const Duration(minutes: 25)),
        notificacionId: 50,
        titulo: 'Reunión de padres de 1ro de Primaria',
        mensaje: 'Se les invita este viernes a las 18:00 en el salón principal.',
        tipo: TipoNotificacion.comunicadoGrado,
        prioridad: PrioridadNotificacion.alta,
      ),
      NotificacionBandeja(
        destinatarioId: 2,
        leido: true,
        recibidoEn: DateTime.now().subtract(const Duration(days: 2)),
        notificacionId: 51,
        titulo: 'Recordatorio de aniversario escolar',
        mensaje: 'La asistencia con uniforme de gala es obligatoria.',
        tipo: TipoNotificacion.avisoGeneral,
        prioridad: PrioridadNotificacion.normal,
      ),
    ],
  );

  const libretaDemo = LibretaEscolarData(
    nivelTipo: 'primaria',
    gestion: '2026',
    turno: 'Mañana',
    codigoRude: '8048001234',
    nombreCompleto: 'Gracia Julie Mamani Rodriguez',
    anioEscolaridad: '1ro de Primaria A',
  );

  void configurarPantalla(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    final modeName = theme.brightness == Brightness.dark ? 'dark' : 'light';

    testWidgets('TareasScreen renders cleanly ($modeName 360x640)', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('tareas-$modeName'),
          overrides: [
            periodosEvaluacionHijoProvider
                .overrideWith((ref, id) async => periodosDemo),
            tareasHijoProvider.overrideWith((ref, params) async => tareasDemo),
          ],
          child: MaterialApp(
            theme: theme,
            home: TareasScreen(hijo: hijoDemo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tareas'), findsOneWidget);
      expect(find.text('1er Trimestre'), findsOneWidget);
      expect(find.text('Práctica de Fracciones y Decimales'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MensualidadesScreen renders cleanly ($modeName 360x640)', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('mens-$modeName'),
          overrides: [
            mensualidadesProvider
                .overrideWith((ref, id) async => mensualidadesDemo),
          ],
          child: MaterialApp(
            theme: theme,
            home: MensualidadesScreen(hijo: hijoDemo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mensualidades'), findsOneWidget);
      expect(find.text('Mensualidad Marzo'), findsOneWidget);
      expect(find.textContaining('Pagar 1 vencida'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CuotasTransporteScreen renders cleanly ($modeName 360x640)', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('transp-$modeName'),
          overrides: [
            cuotasTransporteProvider
                .overrideWith((ref, id) async => cuotasTransporteDemo),
          ],
          child: MaterialApp(
            theme: theme,
            home: CuotasTransporteScreen(hijo: hijoTransporteDemo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Transporte'), findsOneWidget);
      expect(find.text('Transporte Marzo'), findsOneWidget);
      expect(find.textContaining('Pagar 1 vencida'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SeguimientoScreen renders cleanly ($modeName 360x640)', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('seg-$modeName'),
          overrides: [
            hijosProvider.overrideWith((ref) async => [hijoDemo]),
            observacionesHijoProvider
                .overrideWith((ref, id) async => observacionesDemo),
          ],
          child: MaterialApp(
            theme: theme,
            home: SeguimientoScreen(hijoInicial: hijoDemo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Seguimiento'), findsOneWidget);
      expect(find.text('Requiere tu atención'), findsOneWidget);
      expect(find.text('Confirmar lectura'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AlertasScreen renders cleanly ($modeName 360x640)', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('alertas-$modeName'),
          overrides: [
            bandejaProvider.overrideWith(() => _FakeBandejaNotifier(bandejaDemo)),
          ],
          child: MaterialApp(
            theme: theme,
            home: const AlertasScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Avisos'), findsOneWidget);
      expect(find.text('1 sin leer'), findsOneWidget);
      expect(find.text('Reunión de padres de 1ro de Primaria'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('NotasScreen renders cleanly ($modeName 360x640)', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('notas-$modeName'),
          overrides: [
            hijosProvider.overrideWith((ref) async => [hijoDemo]),
            libretaHijoProvider.overrideWith((ref, id) async => libretaDemo),
          ],
          child: MaterialApp(
            theme: theme,
            home: NotasScreen(hijo: hijoDemo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notas y Boletín'), findsOneWidget);
      expect(find.text('Libreta Escolar'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

    testWidgets('NotasScreen Ver en detalle muestra prácticas en curso', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hijosProvider.overrideWith((ref) async => [hijoDemo]),
            libretaHijoProvider.overrideWith((ref, id) async => libretaDemo),
            periodosEvaluacionHijoProvider
                .overrideWith((ref, id) async => periodosDemo),
            boletinDetalleHijoProvider.overrideWith(
              (ref, params) async => [
                BoletinItem(
                  materiaNombre: 'Religión',
                  materiaCodigo: 'REL',
                  notaHacer: 88.9,
                  notaFinal: null,
                  notaMinima: 51,
                  aprobado: false,
                  estadoPeriodo: 'en_curso',
                ),
              ],
            ),
            calificacionesDetalleHijoProvider.overrideWith(
              (ref, params) async => const [
                CalificacionEvaluacionPadre(
                  evaluacionId: 77,
                  matriculaId: 159,
                  puntajeObtenido: 40,
                  puntajeMaximo: 45,
                  evaluacionNombre: 'Práctica de Religión',
                  evaluacionTipo: 'practica',
                  dimensionNombre: 'Hacer',
                  dimensionCodigo: 'HAC',
                  materiaCodigo: 'REL',
                  materiaNombre: 'Religión',
                  visibleParaPadres: true,
                ),
              ],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: NotasScreen(hijo: hijoDemo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ver en detalle'));
      await tester.pumpAndSettle();

      expect(find.text('Religión'), findsOneWidget);
      await tester.tap(find.text('Religión'));
      await tester.pumpAndSettle();

      expect(find.text('Práctica de Religión'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AlertasScreen renders empty state cleanly', (tester) async {
    configurarPantalla(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bandejaProvider.overrideWith(
            () => _FakeBandejaNotifier(const BandejaState(isLoading: false)),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AlertasScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No tienes avisos pendientes por ahora.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
