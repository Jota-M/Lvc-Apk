// lib/providers/materiales_docente_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/materiales_docente.dart';
import '../services/materiales_docente_service.dart';

/// Catálogo de tipos de materiales activos (PDF, Video, PPT, etc.)
final tiposMaterialProvider = FutureProvider<List<TipoMaterial>>((ref) async {
  return MaterialesDocenteService.getTipos();
});

/// Parámetros de consulta y filtrado de materiales
class MaterialesDocenteFiltros {
  final int asignacionDocenteId;
  final int? tipoMaterialId;
  final int? temaId;
  final bool? soloPublicados;
  final bool? esDestacado;
  final int page;
  final int limit;

  const MaterialesDocenteFiltros({
    required this.asignacionDocenteId,
    this.tipoMaterialId,
    this.temaId,
    this.soloPublicados,
    this.esDestacado,
    this.page = 1,
    this.limit = 40,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MaterialesDocenteFiltros &&
          runtimeType == other.runtimeType &&
          asignacionDocenteId == other.asignacionDocenteId &&
          tipoMaterialId == other.tipoMaterialId &&
          temaId == other.temaId &&
          soloPublicados == other.soloPublicados &&
          esDestacado == other.esDestacado &&
          page == other.page &&
          limit == other.limit;

  @override
  int get hashCode => Object.hash(
        asignacionDocenteId,
        tipoMaterialId,
        temaId,
        soloPublicados,
        esDestacado,
        page,
        limit,
      );
}

/// Lista de materiales paginada para una asignación docente
final materialesDocenteProvider =
    FutureProvider.family<MaterialesPaginadosResponse, MaterialesDocenteFiltros>((ref, filtros) async {
  return MaterialesDocenteService.getMateriales(
    asignacionDocenteId: filtros.asignacionDocenteId,
    tipoMaterialId: filtros.tipoMaterialId,
    temaId: filtros.temaId,
    soloPublicados: filtros.soloPublicados,
    esDestacado: filtros.esDestacado,
    page: filtros.page,
    limit: filtros.limit,
  );
});

/// Detalle completo de un material por su ID
final materialDetalleProvider = FutureProvider.family<MaterialDocenteItem, int>((ref, materialId) async {
  return MaterialesDocenteService.getMaterialDetalle(materialId);
});

/// Comentarios y dudas académicas de un material
final comentariosMaterialProvider = FutureProvider.family<List<ComentarioMaterial>, int>((ref, materialId) async {
  return MaterialesDocenteService.getComentarios(materialId);
});

/// Estadísticas de visualización y descargas de un material
final estadisticasMaterialProvider = FutureProvider.family<EstadisticasMaterial, int>((ref, materialId) async {
  return MaterialesDocenteService.getEstadisticas(materialId);
});
