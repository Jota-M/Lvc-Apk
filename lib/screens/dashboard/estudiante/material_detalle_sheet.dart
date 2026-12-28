import 'package:flutter/material.dart';
import '../../../models/materiales.dart';
import '../../../services/estudiante_service.dart';
import 'abrir_material_util.dart';
import 'widgets/estudiante_module_ui.dart';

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

  Color _color(Color fallback) {
    if (widget.material.tipoMaterialColor != null) {
      try {
        final h = widget.material.tipoMaterialColor!.replaceFirst('#', '');
        return Color(int.parse('FF$h', radix: 16));
      } catch (_) {}
    }
    return fallback;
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
    final p = SelectorHijosPalette.of(context);
    final material = widget.material;
    final color = _color(p.accent);

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: p.bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: p.accent.withValues(alpha: p.isDark ? 0.22 : 0.14),
                width: 1.2,
              ),
            ),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: p.subtitleColor.withValues(alpha: 0.30),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                children: [
                  EstudianteIconBox(
                    icon: _iconoTipo(material.tipoMaterialNombre),
                    color: color,
                    size: 46,
                    iconSize: 23,
                    borderRadius: 14,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          material.titulo,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16.5,
                            color: p.titleColor,
                          ),
                        ),
                        if (material.tipoMaterialNombre != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            material.tipoMaterialNombre!,
                            style: TextStyle(
                              fontSize: 12.2,
                              color: p.subtitleColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _cargandoFavorito ? null : _toggleFavorito,
                    icon: _cargandoFavorito
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.accent,
                            ),
                          )
                        : Icon(
                            _esFavorito
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: _esFavorito
                                ? const Color(0xFFF59E0B)
                                : p.subtitleColor,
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
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      material.urlAbrir!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 200,
                      errorBuilder: (_, _, _) => Container(
                        height: 120,
                        color: p.cardBg,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: p.subtitleColor,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (material.descripcion != null &&
                  material.descripcion!.trim().isNotEmpty) ...[
                EstudianteSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(15),
                  child: Text(
                    material.descripcion!,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: p.titleColor,
                    ),
                  ),
                ),
              ],
              if (material.temas.isNotEmpty) ...[
                Text(
                  'TEMAS VINCULADOS',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: p.subtitleColor,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: material.temas
                      .where((t) => t.temaTitulo != null)
                      .map(
                        (t) => EstudianteBadgePill(
                          label: t.temaTitulo!,
                          color: color,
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
                    size: 15,
                    color: p.subtitleColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${material.contadorVistas} vistas',
                    style: TextStyle(
                      fontSize: 12.2,
                      color: p.subtitleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 14.5,
                    color: p.subtitleColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${material.totalComentarios} comentarios',
                    style: TextStyle(
                      fontSize: 12.2,
                      color: p.subtitleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.isDark ? Colors.black : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _abriendo ? null : _abrir,
                  icon: _abriendo
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.isDark ? Colors.black : Colors.white,
                          ),
                        )
                      : Icon(
                          _esImagen
                              ? Icons.fullscreen_rounded
                              : (material.requiereDescarga
                                  ? Icons.download_rounded
                                  : Icons.open_in_new_rounded),
                        ),
                  label: Text(
                    _esImagen
                        ? 'Ver en pantalla completa'
                        : (material.requiereDescarga
                            ? 'Descargar'
                            : 'Abrir material'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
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
    if (t.contains('video')) return Icons.play_circle_outline_rounded;
    if (t.contains('pdf') || t.contains('documento')) {
      return Icons.picture_as_pdf_outlined;
    }
    if (t.contains('imagen') || t.contains('foto')) return Icons.image_outlined;
    if (t.contains('enlace') || t.contains('link')) return Icons.link_rounded;
    if (t.contains('audio')) return Icons.audiotrack_outlined;
    return Icons.insert_drive_file_outlined;
  }
}
