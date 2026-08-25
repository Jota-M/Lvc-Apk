import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/galeria.dart';
import '../services/galeria_service.dart';

/// Fotos vigentes del carrusel institucional. autoDispose porque es
/// contenido que solo importa mientras el home está en pantalla — no
/// hace falta mantenerlo cacheado en memoria para siempre, y así
/// también evitamos el mismo problema que tuvimos con los providers de
/// perfil (ver auth_provider.dart).
final galeriaVigentesProvider = FutureProvider.autoDispose<List<FotoGaleria>>((ref) async {
  return GaleriaService.vigentes();
});