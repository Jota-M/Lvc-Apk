// providers/examen_virtual_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/examen_virtual.dart';
import '../models/examen_virtual_docente.dart';
import '../services/examen_virtual_service.dart';

/// GET /examenes/:evaluacionId/preguntas
final preguntasExamenProvider =
    FutureProvider.autoDispose.family<List<PreguntaExamen>, int>((ref, evaluacionId) async {
  return ExamenVirtualService.listarPreguntas(evaluacionId);
});

/// GET /examenes/:evaluacionId/configuracion
final configuracionExamenProvider =
    FutureProvider.autoDispose.family<ConfiguracionExamen, int>((ref, evaluacionId) async {
  return ExamenVirtualService.obtenerConfiguracion(evaluacionId);
});

/// GET /examenes/:evaluacionId/intentos
final intentosExamenProvider =
    FutureProvider.autoDispose.family<List<IntentoDocenteItem>, int>((ref, evaluacionId) async {
  return ExamenVirtualService.listarIntentos(evaluacionId);
});
