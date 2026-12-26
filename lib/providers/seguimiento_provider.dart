import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/hijo.dart';
import '../models/seguimiento.dart';
import '../services/seguimiento_service.dart';
import 'hijos_provider.dart';

/// Observaciones de un hijo puntual — GET /seguimiento/padre/observaciones-hijo.
/// Mismo patrón que useObservacionesHijo() en la web: matricula_id y
/// padre_familia_id se resuelven acá adentro a partir de hijosProvider,
/// nadie de afuera tiene que pedirlos aparte.
final observacionesHijoProvider =
FutureProvider.autoDispose.family<ObservacionesHijoResponse, int>((ref, estudianteId) async {
  final hijos = await ref.watch(hijosProvider.future);

  Hijo? hijo;
  for (final h in hijos) {
    if (h.estudianteId == estudianteId) {
      hijo = h;
      break;
    }
  }

  if (hijo == null || hijo.matriculaId == null) {
    debugPrint(
      'observacionesHijoProvider($estudianteId): sin hijo o sin matriculaId '
      '(hijo=${hijo != null}, matriculaId=${hijo?.matriculaId})',
    );
    return ObservacionesHijoResponse(observaciones: [], total: 0, noLeidas: 0);
  }

  if (hijo.padreFamiliaId == null) {
    debugPrint(
      'observacionesHijoProvider($estudianteId): padreFamiliaId es null; '
      'se enviará la petición sin padre_familia_id.',
    );
  }

  return SeguimientoService.observacionesHijo(
    matriculaId: hijo.matriculaId!,
    padreFamiliaId: hijo.padreFamiliaId,
    periodoAcademicoId: hijo.periodoAcademicoId,
  );
});

/// Para el badge de la card "Seguimiento" en el home — igual que hace la
/// propia web al entrar a la pantalla (que arranca mostrando el primer
/// hijo como activo), mostramos el estado del primer hijo de la lista.
/// No existe un endpoint de "resumen combinado de todos los hijos" que
/// la web use para esto — no hay que inventarlo del lado de la app.
final seguimientoBadgeHomeProvider = FutureProvider.autoDispose<ObservacionesHijoResponse>((ref) async {
  final hijos = await ref.watch(hijosProvider.future);
  if (hijos.isEmpty) return ObservacionesHijoResponse(observaciones: [], total: 0, noLeidas: 0);
  return ref.watch(observacionesHijoProvider(hijos.first.estudianteId).future);
});

/// Acusa recibo de una observación e invalida lo que depende de ese
/// estado, para que se vea reflejado al instante.
Future<void> acusarReciboObservacion(
    WidgetRef ref, {
      required int observacionId,
      required int estudianteId,
      int? padreFamiliaId,
      String? comentario,
    }) async {
  await SeguimientoService.acusarRecibo(
    observacionPedagogicaId: observacionId,
    padreFamiliaId: padreFamiliaId,
    comentario: comentario,
  );
  ref.invalidate(observacionesHijoProvider(estudianteId));
  ref.invalidate(seguimientoBadgeHomeProvider);
}