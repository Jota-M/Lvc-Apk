// screens/dashboard/docente/notas/widgets/visor_imagen_adjunta_dialog.dart

import 'package:flutter/material.dart';

class VisorImagenAdjuntaDialog extends StatefulWidget {
  const VisorImagenAdjuntaDialog({
    super.key,
    required this.imageUrl,
    required this.titulo,
  });

  final String imageUrl;
  final String titulo;

  static Future<void> mostrar(BuildContext context, {required String imageUrl, required String titulo}) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      builder: (_) => VisorImagenAdjuntaDialog(imageUrl: imageUrl, titulo: titulo),
    );
  }

  @override
  State<VisorImagenAdjuntaDialog> createState() => _VisorImagenAdjuntaDialogState();
}

class _VisorImagenAdjuntaDialogState extends State<VisorImagenAdjuntaDialog> {
  final TransformationController _controller = TransformationController();
  int _quarterTurns = 0;

  void _rotarDerecha() {
    setState(() {
      _quarterTurns = (_quarterTurns + 1) % 4;
    });
  }

  void _rotarIzquierda() {
    setState(() {
      _quarterTurns = (_quarterTurns + 3) % 4;
    });
  }

  void _resetZoom() {
    setState(() {
      _controller.value = Matrix4.identity();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          color: const Color(0xFF09101D),
          child: Column(
            children: [
              // Barra superior
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: Colors.black.withValues(alpha: 0.5),
                child: Row(
                  children: [
                    const Icon(Icons.image_rounded, color: Color(0xFFFACC15), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.titulo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Cerrar',
                    ),
                  ],
                ),
              ),

              // Área de imagen con zoom y paneo interactivo
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: Colors.black,
                  child: Center(
                    child: InteractiveViewer(
                      transformationController: _controller,
                      minScale: 0.5,
                      maxScale: 6.0,
                      child: RotatedBox(
                        quarterTurns: _quarterTurns,
                        child: Image.network(
                          widget.imageUrl,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            final total = loadingProgress.expectedTotalBytes;
                            final loaded = loadingProgress.cumulativeBytesLoaded;
                            return Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircularProgressIndicator(color: Color(0xFFFACC15)),
                                  const SizedBox(height: 12),
                                  Text(
                                    total != null
                                        ? '${(loaded / total * 100).toInt()}% descargando...'
                                        : 'Cargando imagen...',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) => const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.broken_image_rounded, color: Colors.redAccent, size: 48),
                                  SizedBox(height: 8),
                                  Text(
                                    'No se pudo cargar la imagen adjunta.',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Barra de herramientas inferior (Rotación, Reset)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.black.withValues(alpha: 0.6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.rotate_left_rounded, color: Colors.white),
                      onPressed: _rotarIzquierda,
                      tooltip: 'Rotar 90° izquierda',
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: const Icon(Icons.rotate_right_rounded, color: Colors.white),
                      onPressed: _rotarDerecha,
                      tooltip: 'Rotar 90° derecha',
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      icon: const Icon(Icons.restart_alt_rounded, size: 18, color: Color(0xFFFACC15)),
                      label: const Text(
                        'Restablecer zoom',
                        style: TextStyle(color: Color(0xFFFACC15), fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      onPressed: _resetZoom,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

