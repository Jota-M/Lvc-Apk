import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/galeria.dart';
import '../providers/galeria_provider.dart';

/// Carrusel de fotos institucionales del home — GET /galeria/vigentes.
/// Usa `AspectRatio(16 / 10)` para dar mejor proporción visual en cualquier
/// pantalla sin recortar excesivamente las fotos, y permite abrir cada imagen
/// en pantalla completa con zoom.
class CarruselColegio extends ConsumerStatefulWidget {
  const CarruselColegio({super.key});

  @override
  ConsumerState<CarruselColegio> createState() => _CarruselColegioState();
}

class _CarruselColegioState extends ConsumerState<CarruselColegio> {
  final _controller = PageController();
  int _pagina = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _abrirFoto(BuildContext context, FotoGaleria foto) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: Image.network(
                      foto.imagenUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        );
                      },
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.photo_outlined,
                          color: Colors.white54,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: const CircleBorder(),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ),
              ),
              if (foto.titulo.trim().isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.78),
                        ],
                      ),
                    ),
                    child: Text(
                      foto.titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final fotosAsync = ref.watch(galeriaVigentesProvider);

    return fotosAsync.when(
      loading: () => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Container(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.4,
            ),
            child: const Center(child: CircularProgressIndicator()),
          ),
        ),
      ),
      // Contenido decorativo: si falla o no hay fotos, no ocupa espacio.
      error: (_, _) => const SizedBox.shrink(),
      data: (fotos) {
        if (fotos.isEmpty) return const SizedBox.shrink();

        return Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _pagina = i),
                  itemCount: fotos.length,
                  itemBuilder: (context, i) {
                    final foto = fotos[i];
                    return GestureDetector(
                      onTap: () => _abrirFoto(context, foto),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            foto.imagenUrl,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -0.2),
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Container(
                                color: theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.4),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, _, _) => Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    primary.withValues(alpha: 0.85),
                                    primary.withValues(alpha: 0.4),
                                  ],
                                ),
                              ),
                              child: Icon(
                                Icons.photo_outlined,
                                color: theme.colorScheme.onPrimary.withValues(
                                  alpha: 0.5,
                                ),
                                size: 32,
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                28,
                                14,
                                12,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.62),
                                  ],
                                ),
                              ),
                              child: Text(
                                foto.titulo,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            if (fotos.length > 1) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(fotos.length, (i) {
                  final activo = i == _pagina;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: activo ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: activo
                          ? primary
                          : theme.colorScheme.onSurface.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ],
          ],
        );
      },
    );
  }
}
