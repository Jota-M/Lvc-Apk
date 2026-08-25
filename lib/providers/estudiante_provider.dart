import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/estudiante_perfil.dart';
import '../services/estudiante_service.dart';

final estudiantePerfilProvider = FutureProvider.autoDispose<EstudiantePerfil>((ref) async {
  return EstudianteService.perfil();
});