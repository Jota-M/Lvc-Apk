import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/favorito.dart';
import '../../../providers/favoritos_provider.dart';
import '../../../services/estudiante_service.dart';
import 'abrir_material_util.dart';

Color _colorTipo(String? hex) {
  if (hex != null) {
    try {
      final h = hex.replaceFirst('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {}
  }
  return const Color(0xFFF59E0B);
}

class FavoritosTab extends ConsumerWidget {
  const FavoritosTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritosAsync = ref.watch(favoritosProvider);

    return favoritosAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar favoritos: $e')),
      data: (favoritos) {
        if (favoritos.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_border_rounded, size: 48, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Todavía no marcaste materiales como favoritos.', textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: favoritos.length,
          itemBuilder: (context, i) => _FavoritoCard(item: favoritos[i]),
        );
      },
    );
  }
}

class _FavoritoCard extends ConsumerStatefulWidget {
  const _FavoritoCard({required this.item});
  final FavoritoItem item;

  @override
  ConsumerState<_FavoritoCard> createState() => _FavoritoCardState();
}

class _FavoritoCardState extends ConsumerState<_FavoritoCard> {
  bool _quitando = false;

  Future<void> _quitarFavorito() async {
    setState(() => _quitando = true);
    try {
      await EstudianteService.toggleFavorito(widget.item.materialAcademicoId);
      ref.invalidate(favoritosProvider);
    } catch (_) {
      if (mounted) {
        setState(() => _quitando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo quitar de favoritos.')),
        );
      }
    }
  }

  Future<void> _abrir() async {
    final url = widget.item.urlAbrir;
    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este material no tiene un archivo o enlace asociado.')),
      );
      return;
    }
    EstudianteService.registrarAcceso(widget.item.materialAcademicoId).catchError((_) {});
    await abrirMaterial(
      context,
      url: url,
      titulo: widget.item.materialTitulo,
      tipoNombre: widget.item.tipoMaterialNombre,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorTipo(widget.item.tipoMaterialColor);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _abrir,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(11)),
                alignment: Alignment.center,
                child: Icon(Icons.insert_drive_file_outlined, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.materialTitulo,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.item.tipoMaterialNombre != null)
                      Text(widget.item.tipoMaterialNombre!, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                  ],
                ),
              ),
              _quitando
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : IconButton(
                onPressed: _quitarFavorito,
                icon: const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 22),
                tooltip: 'Quitar de favoritos',
              ),
            ],
          ),
        ),
      ),
    );
  }
}