import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materiales.dart';
import '../../../providers/materiales_provider.dart';
import 'material_detalle_sheet.dart';

Color _colorTipo(String? hex) {
  if (hex != null) {
    try {
      final h = hex.replaceFirst('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {}
  }
  return const Color(0xFF3B82F6);
}

IconData _iconoTipo(String? tipo) {
  final t = (tipo ?? '').toLowerCase();
  if (t.contains('video')) return Icons.play_circle_outline;
  if (t.contains('pdf') || t.contains('documento')) return Icons.picture_as_pdf_outlined;
  if (t.contains('imagen') || t.contains('foto')) return Icons.image_outlined;
  if (t.contains('enlace') || t.contains('link')) return Icons.link;
  if (t.contains('audio')) return Icons.audiotrack_outlined;
  return Icons.insert_drive_file_outlined;
}

/// Lista de materiales de una materia. `temaId` null = todos los
/// materiales de la materia; con valor = solo los de ese tema.
class MaterialesListView extends ConsumerWidget {
  const MaterialesListView({super.key, required this.asignacionDocenteId, this.temaId});

  final int asignacionDocenteId;
  final int? temaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = (asignacionDocenteId: asignacionDocenteId, temaId: temaId);
    final materialesAsync = ref.watch(materialesProvider(params));

    return materialesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar materiales: $e')),
      data: (materiales) {
        if (materiales.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('El docente todavía no publicó materiales acá.', textAlign: TextAlign.center),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: materiales.length,
          itemBuilder: (context, i) => _MaterialCard(material: materiales[i]),
        );
      },
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.material});
  final MaterialItem material;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorTipo(material.tipoMaterialColor);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => mostrarDetalleMaterial(context, material),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(11)),
                alignment: Alignment.center,
                child: Icon(_iconoTipo(material.tipoMaterialNombre), color: color, size: 20),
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
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (material.esFavorito) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (material.tipoMaterialNombre != null)
                          Text(material.tipoMaterialNombre!, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                        if (!material.yaAccedido) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                            child: Text('Nuevo', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}