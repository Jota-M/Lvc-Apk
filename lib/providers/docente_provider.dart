import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/docente_perfil.dart';
import '../services/docente_service.dart';

final docentePerfilProvider = FutureProvider.autoDispose<DocentePerfil>((ref) async {
  return DocenteService.miPerfil();
});