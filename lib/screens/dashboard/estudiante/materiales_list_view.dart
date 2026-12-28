import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materiales.dart';
import '../../../providers/materiales_provider.dart';
import 'material_detalle_sheet.dart';
import 'widgets/estudiante_module_ui.dart';

Color _colorTipo(String? hex, Color fallback) {
  if (hex != null) {
    try {
      final h = hex.replaceFirst('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {}
  }
  return fallback;
}

IconData _iconoTipo(String? tipo) {
  final t = (tipo ?? '').toLowerCase();
  if (t.contains('video')) return Icons.play_circle_outline_rounded;
  if (t.contains('pdf') || t.contains('documento')) {
    return Icons.picture_as_pdf_outlined;
  }
  if (t.contains('imagen') || t.contains('foto')) return Icons.image_outlined;
  if (t.contains('enlace') || t.contains('link')) return Icons.link_rounded;
  if (t.contains('audio')) return Icons.audiotrack_outlined;
  return Icons.insert_drive_file_outlined;
}

/// Lista de materiales de una materia. `temaId` null = todos los
/// materiales de la materia; con valor = solo los de ese tema.
class MaterialesListView extends ConsumerWidget {
  const MaterialesListView({
    super.key,
    required this.asignacionDocenteId,
    this.temaId,
  });

  final int asignacionDocenteId;
  final int? temaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final params = (asignacionDocenteId: asignacionDocenteId, temaId: temaId);
    final materialesAsync = ref.watch(materialesProvider(params));

    return RefreshIndicator(
      color: p.accent,
      onRefresh: () async => ref.invalidate(materialesProvider(params)),
      child: materialesAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
        error: (e, _) => EstudiantePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No se pudieron cargar los materiales.\n$e',
          onRetry: () => ref.invalidate(materialesProvider(params)),
        ),
        data: (materiales) {
          if (materiales.isEmpty) {
            return const EstudiantePullToRefreshState(
              icon: Icons.folder_open_rounded,
              mensaje: 'El docente todavía no publicó materiales acá.',
            );
          }
          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            itemCount: materiales.length,
            itemBuilder: (context, i) => _MaterialCard(material: materiales[i]),
          );
        },
      ),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.material});
  final MaterialItem material;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorTipo(material.tipoMaterialColor, p.accent);

    return EstudianteSurfaceCard(
      accentOverride: color,
      padding: const EdgeInsets.all(13),
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 16,
      onTap: () => mostrarDetalleMaterial(context, material),
      child: Row(
        children: [
          EstudianteIconBox(
            icon: _iconoTipo(material.tipoMaterialNombre),
            color: color,
            size: 42,
            iconSize: 21,
            borderRadius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        material.titulo,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: p.titleColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (material.esFavorito) ...[
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Color(0xFFF59E0B),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (material.tipoMaterialNombre != null)
                      EstudianteBadgePill(
                        label: material.tipoMaterialNombre!,
                        color: color,
                      ),
                    if (!material.yaAccedido)
                      const EstudianteBadgePill(
                        label: 'Nuevo',
                        color: Color(0xFF10B981),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          EstudianteChevronCircle(color: color),
        ],
      ),
    );
  }
}
