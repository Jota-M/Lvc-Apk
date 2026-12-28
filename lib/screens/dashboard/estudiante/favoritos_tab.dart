import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/favorito.dart';
import '../../../providers/favoritos_provider.dart';
import '../../../services/estudiante_service.dart';
import 'abrir_material_util.dart';
import 'widgets/estudiante_module_ui.dart';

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
    final p = SelectorHijosPalette.of(context);
    final favoritosAsync = ref.watch(favoritosProvider);

    return RefreshIndicator(
      color: p.accent,
      onRefresh: () async => ref.invalidate(favoritosProvider),
      child: favoritosAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
        error: (e, _) => EstudiantePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No se pudieron cargar los favoritos.\n$e',
          onRetry: () => ref.invalidate(favoritosProvider),
        ),
        data: (favoritos) {
          if (favoritos.isEmpty) {
            return const EstudiantePullToRefreshState(
              icon: Icons.star_border_rounded,
              mensaje: 'Todavía no marcaste materiales como favoritos.',
            );
          }
          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            itemCount: favoritos.length,
            itemBuilder: (context, i) => _FavoritoCard(item: favoritos[i]),
          );
        },
      ),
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
        const SnackBar(
          content: Text('Este material no tiene un archivo o enlace asociado.'),
        ),
      );
      return;
    }
    EstudianteService.registrarAcceso(widget.item.materialAcademicoId)
        .catchError((_) {});
    await abrirMaterial(
      context,
      url: url,
      titulo: widget.item.materialTitulo,
      tipoNombre: widget.item.tipoMaterialNombre,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorTipo(widget.item.tipoMaterialColor);

    return EstudianteSurfaceCard(
      accentOverride: color,
      padding: const EdgeInsets.all(13),
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 16,
      onTap: _abrir,
      child: Row(
        children: [
          EstudianteIconBox(
            icon: Icons.insert_drive_file_outlined,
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
                Text(
                  widget.item.materialTitulo,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: p.titleColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.item.tipoMaterialNombre != null) ...[
                  const SizedBox(height: 5),
                  EstudianteBadgePill(
                    label: widget.item.tipoMaterialNombre!,
                    color: color,
                  ),
                ],
              ],
            ),
          ),
          _quitando
              ? Padding(
                  padding: const EdgeInsets.all(10),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: p.accent,
                    ),
                  ),
                )
              : IconButton(
                  onPressed: _quitarFavorito,
                  icon: const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFF59E0B),
                    size: 22,
                  ),
                  tooltip: 'Quitar de favoritos',
                ),
        ],
      ),
    );
  }
}
