import 'package:flutter/material.dart';
import '../../../models/materiales.dart';
import '../../../services/estudiante_service.dart';
import 'abrir_material_util.dart';

Future<void> mostrarDetalleMaterial(
  BuildContext context,
  MaterialItem material,
) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MaterialDetalleSheet(material: material),
  );
}

class _MaterialDetalleSheet extends StatefulWidget {
  const _MaterialDetalleSheet({required this.material});
  final MaterialItem material;

  @override
  State<_MaterialDetalleSheet> createState() => _MaterialDetalleSheetState();
}

class _MaterialDetalleSheetState extends State<_MaterialDetalleSheet> {
  late bool _esFavorito;
  bool _cargandoFavorito = false;
  bool _abriendo = false;

  @override
  void initState() {
    super.initState();
    _esFavorito = widget.material.esFavorito;
  }

  Future<void> _toggleFavorito() async {
    setState(() => _cargandoFavorito = true);
    try {
      final nuevoEstado = await EstudianteService.toggleFavorito(
        widget.material.id,
      );
      setState(() => _esFavorito = nuevoEstado);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo actualizar el favorito.')),
        );
      }
    } finally {
      if (mounted) setState(() => _cargandoFavorito = false);
    }
  }

  bool get _esPdf {
    final mime = (widget.material.tipoMime ?? '').toLowerCase();
    final url = widget.material.urlAbrir ?? '';
    return mime.contains('pdf') || url.toLowerCase().endsWith('.pdf');
  }

  Future<void> _abrir() async {
    final url = widget.material.urlAbrir;
    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este material no tiene un archivo o enlace asociado.'),
        ),
      );
      return;
    }
    setState(() => _abriendo = true);
    try {
      // Registrar acceso no debe bloquear la apertura si falla.
      EstudianteService.registrarAcceso(
        widget.material.id,
        tipoAccion: widget.material.requiereDescarga
            ? 'descarga'
            : 'visualizacion',
      ).catchError((_) {});

      if (!mounted) return;
      await abrirMaterial(
        context,
        url: url,
        titulo: widget.material.titulo,
        tipoNombre: widget.material.tipoMaterialNombre,
        tipoMime: widget.material.tipoMime,
      );
    } finally {
      if (mounted) setState(() => _abriendo = false);
    }
  }

  Color get _color {
    if (widget.material.tipoMaterialColor != null) {
      try {
        final h = widget.material.tipoMaterialColor!.replaceFirst('#', '');
        return Color(int.parse('FF$h', radix: 16));
      } catch (_) {}
    }
    return const Color(0xFF3B82F6);
  }

  bool get _esImagen {
    final tipo = (widget.material.tipoMaterialNombre ?? '').toLowerCase();
    final mime = (widget.material.tipoMime ?? '').toLowerCase();
    return tipo.contains('imagen') ||
        tipo.contains('foto') ||
        mime.startsWith('image/');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final material = widget.material;

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _iconoTipo(material.tipoMaterialNombre),
                      color: _color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          material.titulo,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        if (material.tipoMaterialNombre != null)
                          Text(
                            material.tipoMaterialNombre!,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _cargandoFavorito ? null : _toggleFavorito,
                    icon: _cargandoFavorito
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _esFavorito
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: _esFavorito
                                ? const Color(0xFFF59E0B)
                                : Colors.grey,
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_esImagen && material.urlAbrir != null) ...[
                GestureDetector(
                  onTap: () => abrirMaterial(
                    context,
                    url: material.urlAbrir!,
                    titulo: material.titulo,
                    tipoNombre: material.tipoMaterialNombre,
                    tipoMime: material.tipoMime,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      material.urlAbrir!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 200,
                      errorBuilder: (_, _, _) => Container(
                        height: 120,
                        color: Colors.grey.shade200,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (material.descripcion != null &&
                  material.descripcion!.trim().isNotEmpty) ...[
                Text(
                  material.descripcion!,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 16),
              ],
              if (material.temas.isNotEmpty) ...[
                Text(
                  'Temas vinculados',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: material.temas
                      .where((t) => t.temaTitulo != null)
                      .map(
                        (t) => Chip(
                          label: Text(
                            t.temaTitulo!,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Icon(
                    Icons.visibility_outlined,
                    size: 14,
                    color: Colors.grey.shade500,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${material.contadorVistas} vistas',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(width: 14),
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 14,
                    color: Colors.grey.shade500,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${material.totalComentarios} comentarios',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _abriendo ? null : _abrir,
                  icon: _abriendo
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _esImagen
                              ? Icons.fullscreen
                              : (material.requiereDescarga
                                    ? Icons.download_outlined
                                    : Icons.open_in_new),
                        ),
                  label: Text(
                    _esImagen
                        ? 'Ver en pantalla completa'
                        : (material.requiereDescarga
                              ? 'Descargar'
                              : 'Abrir material'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _iconoTipo(String? tipo) {
    final t = (tipo ?? '').toLowerCase();
    if (t.contains('video')) return Icons.play_circle_outline;
    if (t.contains('pdf') || t.contains('documento'))
      return Icons.picture_as_pdf_outlined;
    if (t.contains('imagen') || t.contains('foto')) return Icons.image_outlined;
    if (t.contains('enlace') || t.contains('link')) return Icons.link;
    if (t.contains('audio')) return Icons.audiotrack_outlined;
    return Icons.insert_drive_file_outlined;
  }
}
