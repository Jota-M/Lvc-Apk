import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/core/theme/app_theme.dart';
import 'package:lvc_platform/models/hijo.dart';
import 'package:lvc_platform/models/notificacion_bandeja.dart';
import 'package:lvc_platform/models/seguimiento.dart';
import 'package:lvc_platform/providers/hijos_provider.dart';
import 'package:lvc_platform/providers/notificacion_provider.dart';
import 'package:lvc_platform/providers/seguimiento_provider.dart';
import 'package:lvc_platform/screens/dashboard/padre/alertas_screen.dart';
import 'package:lvc_platform/screens/dashboard/padre/seguimiento_screen.dart';

class _TestBandejaNotifier extends BandejaNotifier {
  _TestBandejaNotifier({
    this.paginaRespuesta,
    this.errorALanzar,
  });

  final BandejaPagina? paginaRespuesta;
  final Object? errorALanzar;
  int fetchCalls = 0;
  int? lastPage;
  int? lastLimit;

  @override
  Future<BandejaPagina> fetchPagina(int page, int limit) async {
    fetchCalls++;
    lastPage = page;
    lastLimit = limit;
    if (errorALanzar != null) {
      throw errorALanzar!;
    }
    return paginaRespuesta ?? BandejaPagina(notificaciones: [], noLeidas: 0);
  }
}

void main() {
  group('BandejaNotifier real build/_cargar', () {
    test('initializes asynchronously without reading uninitialized state and loads notifications', () async {
      final notif = NotificacionBandeja(
        destinatarioId: 1,
        leido: false,
        recibidoEn: DateTime(2026, 12, 26, 10, 0),
        notificacionId: 99,
        titulo: 'Aviso importante',
        mensaje: 'Reunión mañana a las 08:00.',
        tipo: TipoNotificacion.avisoGeneral,
        prioridad: PrioridadNotificacion.normal,
      );
      final notifier = _TestBandejaNotifier(
        paginaRespuesta: BandejaPagina(notificaciones: [notif], noLeidas: 1),
      );
      final container = ProviderContainer(
        overrides: [
          bandejaProvider.overrideWith(() => notifier),
        ],
      );
      addTearDown(container.dispose);

      // Initial state starts loading without throwing StateError.
      final initial = container.read(bandejaProvider);
      expect(initial.isLoading, isTrue);
      expect(initial.error, isNull);

      // Let the deferred microtask and async fetch finish.
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final loaded = container.read(bandejaProvider);
      expect(notifier.fetchCalls, 1);
      expect(notifier.lastPage, 1);
      expect(notifier.lastLimit, 20);
      expect(loaded.isLoading, isFalse);
      expect(loaded.error, isNull);
      expect(loaded.noLeidas, 1);
      expect(loaded.notificaciones.map((n) => n.notificacionId), [99]);
    });

    testWidgets('sets error state on fetch failure and AlertasScreen renders retry', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final notifier = _TestBandejaNotifier(
        errorALanzar: Exception('boom'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bandejaProvider.overrideWith(() => notifier),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const AlertasScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(notifier.fetchCalls, 1);
      expect(find.text('No se pudieron cargar los avisos.'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Hijo.fromJson padreFamiliaId parsing', () {
    Map<String, dynamic> baseJson() => {
          'estudiante_id': 15,
          'estudiante_codigo': 'EST-015',
          'nombres': 'Gracia',
          'apellidos': 'Mamani',
          'total_mensualidades': 10,
          'mensualidades_pagadas': 5,
          'mensualidades_pendientes': 5,
          'matricula_id': 159,
          'periodo_academico_id': 4,
        };

    test('reads padre_familia_id from child json', () {
      final hijo = Hijo.fromJson({...baseJson(), 'padre_familia_id': '28'});
      expect(hijo.padreFamiliaId, 28);
    });

    test('falls back to padre_id in child json', () {
      final hijo = Hijo.fromJson({...baseJson(), 'padre_id': 31});
      expect(hijo.padreFamiliaId, 31);
    });

    test('falls back to defaultPadreFamiliaId when omitted on child json', () {
      final hijo = Hijo.fromJson(baseJson(), defaultPadreFamiliaId: 42);
      expect(hijo.padreFamiliaId, 42);
    });
  });

  group('SeguimientoScreen fresh fetch', () {
    testWidgets('invalidates cached observacionesHijoProvider on mount even when home badge watches it', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final hijo = Hijo(
        estudianteId: 15,
        estudianteCodigo: 'EST-015',
        nombres: 'Gracia',
        apellidos: 'Mamani',
        grado: '1ro de Primaria',
        paralelo: 'A',
        totalMensualidades: 10,
        mensualidadesPagadas: 5,
        mensualidadesPendientes: 5,
        matriculaId: 159,
        periodoAcademicoId: 4,
        padreFamiliaId: 28,
      );

      var fetchCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hijosProvider.overrideWith((ref) async => [hijo]),
            observacionesHijoProvider.overrideWith((ref, id) async {
              fetchCount++;
              return ObservacionesHijoResponse(
                observaciones: [],
                total: 0,
                noLeidas: 0,
              );
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Consumer(
              builder: (context, ref, _) {
                // Keep home badge subscribed so provider stays pinned in cache.
                ref.watch(seguimientoBadgeHomeProvider);
                return SeguimientoScreen(hijoInicial: hijo);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // First fetch from initial watch, second from SeguimientoScreen post-frame invalidation.
      expect(fetchCount, greaterThanOrEqualTo(2));
      expect(tester.takeException(), isNull);
    });
  });
}
