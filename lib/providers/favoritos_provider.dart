import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/favorito.dart';
import '../services/estudiante_service.dart';

/// Materiales favoritos del estudiante (global, no depende de materia).
final favoritosProvider = FutureProvider<List<FavoritoItem>>((ref) async {
  return EstudianteService.favoritos();
});