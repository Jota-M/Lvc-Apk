import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/notas_docente.dart';
import '../../../models/tarea.dart';
import '../../../services/estudiante_service.dart';
import 'abrir_material_util.dart';
import 'image_viewer_screen.dart';
import 'pdf_viewer_screen.dart';
import 'rendir_examen_screen.dart';
import 'widgets/estudiante_module_ui.dart';

const Map<String, Color> _dimColores = {
  'SER': Color(0xFF10B981),
  'SAB': Color(0xFF3B82F6),
  'HAC': Color(0xFFF59E0B),
  'AUT': Color(0xFF8B5CF6),
};

Future<bool?> mostrarDetalleTarea(
  BuildContext context,
  TareaEstudiante tarea,
) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TareaDetalleSheet(tarea: tarea),
  );
}

class _TareaDetalleSheet extends StatelessWidget {
  const _TareaDetalleSheet({required this.tarea});
  final TareaEstudiante tarea;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _dimColores[tarea.dimensionCodigo] ?? p.accent;
    final tieneCalificacion = tarea.puntajeObtenido != null;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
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

              // ── Materia + dimensión ──
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  EstudianteBadgePill(
                    label: tarea.materiaNombre,
                    color: color,
                  ),
                  EstudianteBadgePill(
                    label: tarea.dimensionNombre,
                    color: p.subtitleColor,
                  ),
                  if (tarea.tipo != null && tarea.tipo!.trim().isNotEmpty)
                    Text(
                      '· ${tarea.tipo}',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.subtitleColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Título ──
              Text(
                tarea.evaluacionNombre,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: p.titleColor,
                  letterSpacing: -0.3,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Vale ${tarea.puntajeMaximo.toStringAsFixed(0)} pts'
                '${tarea.pesoEnDimension != null ? ' · ${tarea.pesoEnDimension!.toStringAsFixed(0)}% de ${tarea.dimensionNombre}' : ''}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.subtitleColor,
                  fontWeight: FontWeight.w600,
                ),
              ),

              if (tarea.esVirtual) ...[
                const SizedBox(height: 16),
                EstudianteSurfaceCard(
                  highlighted: true,
                  accentOverride: p.accent,
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          EstudianteIconBox(
                            icon: Icons.computer_rounded,
                            color: p.accent,
                            size: 38,
                            iconSize: 20,
                            borderRadius: 11,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Examen Virtual en Línea',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                    color: p.isDark ? p.accent : p.accentDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tarea.duracionMinutos != null
                                      ? 'Duración: ${tarea.duracionMinutos} minutos desde que inicias.'
                                      : 'Sin límite de tiempo configurado.',
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    color: p.subtitleColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (tarea.estadoCalculado != EstadoTarea.entregado) ...[
                        const SizedBox(height: 13),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: p.accent,
                              foregroundColor:
                                  p.isDark ? Colors.black : Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RendirExamenScreen(
                                    evaluacionId: tarea.evaluacionId,
                                    evaluacionNombre: tarea.evaluacionNombre,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text(
                              'Comenzar Examen Virtual',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // ── Fechas ──
              _SeccionFechas(tarea: tarea),

              if (tarea.descripcion != null &&
                  tarea.descripcion!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                EstudianteSurfaceCard(
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SeccionTitulo('Descripción'),
                      const SizedBox(height: 6),
                      Text(
                        tarea.descripcion!,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: p.titleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (tarea.instrucciones != null &&
                  tarea.instrucciones!.trim().isNotEmpty &&
                  !((tarea.dimensionCodigo == 'AUT' ||
                          tarea.dimensionCodigo == 'AUTO') &&
                      esInstruccionPreguntasAutoevaluacion(
                        tarea.instrucciones,
                      ))) ...[
                const SizedBox(height: 12),
                EstudianteSurfaceCard(
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SeccionTitulo('Instrucciones'),
                      const SizedBox(height: 6),
                      Text(
                        tarea.instrucciones!,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: p.titleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (tarea.fotoUrl != null || tarea.pdfUrl != null) ...[
                const SizedBox(height: 12),
                EstudianteSurfaceCard(
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SeccionTitulo('Adjuntos'),
                      const SizedBox(height: 10),
                      if (tarea.fotoUrl != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ImageViewerScreen(
                                  url: tarea.fotoUrl!,
                                  titulo: tarea.evaluacionNombre,
                                ),
                              ),
                            ),
                            child: Image.network(
                              tarea.fotoUrl!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: 180,
                              errorBuilder: (_, _, _) => Container(
                                height: 100,
                                color: p.bgColor,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: p.subtitleColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (tarea.pdfUrl != null)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor:
                                  p.isDark ? p.accent : p.accentDark,
                              side: BorderSide(
                                color: p.accent
                                    .withValues(alpha: p.isDark ? 0.35 : 0.28),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PdfViewerScreen(
                                  url: tarea.pdfUrl!,
                                  titulo: tarea.evaluacionNombre,
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.picture_as_pdf_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Ver PDF adjunto',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
              if (tarea.permiteEntregaArchivo &&
                  !tarea.esVirtual &&
                  tarea.dimensionCodigo != 'AUT' &&
                  tarea.dimensionCodigo != 'AUTO') ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2),
                  child: _SeccionTitulo('Entrega por plataforma'),
                ),
                const SizedBox(height: 8),
                _EntregaPlataformaSection(tarea: tarea),
                const SizedBox(height: 16),
              ],
              if (tarea.dimensionCodigo == 'AUT' ||
                  tarea.dimensionCodigo == 'AUTO') ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2),
                  child: _SeccionTitulo('Autoevaluación'),
                ),
                const SizedBox(height: 8),
                _AutoevaluacionForm(tarea: tarea),
              ] else ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2),
                  child: _SeccionTitulo('Calificación'),
                ),
                const SizedBox(height: 8),
                _CalificacionBox(
                  tarea: tarea,
                  tiene: tieneCalificacion,
                  color: color,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SeccionTitulo extends StatelessWidget {
  const _SeccionTitulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Text(
      texto.toUpperCase(),
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: p.subtitleColor,
        letterSpacing: 0.4,
      ),
    );
  }
}

class _SeccionFechas extends StatelessWidget {
  const _SeccionFechas({required this.tarea});
  final TareaEstudiante tarea;

  String _fmt(String iso) {
    try {
      final d = DateTime.parse(iso);
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final items = <(IconData, String, String)>[
      if (tarea.fechaEvaluacion != null)
        (
          Icons.event_outlined,
          'Fecha de evaluación',
          _fmt(tarea.fechaEvaluacion!),
        ),
      if (tarea.fechaLimite != null)
        (
          Icons.timer_outlined,
          'Fecha límite de entrega',
          _fmt(tarea.fechaLimite!),
        ),
    ];
    if (items.isEmpty) return const SizedBox.shrink();

    return EstudianteSurfaceCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  items[i].$1,
                  size: 16,
                  color: p.isDark ? p.accent : p.accentDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    items[i].$2,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.subtitleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  items[i].$3,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: p.titleColor,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CalificacionBox extends StatelessWidget {
  const _CalificacionBox({
    required this.tarea,
    required this.tiene,
    required this.color,
  });

  final TareaEstudiante tarea;
  final bool tiene;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    if (tarea.estaAusente) {
      return EstudianteSurfaceCard(
        highlighted: true,
        accentOverride: const Color(0xFF6B7280),
        margin: EdgeInsets.zero,
        child: Row(
          children: [
            const EstudianteIconBox(
              icon: Icons.person_off_rounded,
              color: Color(0xFF6B7280),
              size: 38,
              iconSize: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Marcado como ausente en esta evaluación.',
                style: TextStyle(
                  fontSize: 13.2,
                  fontWeight: FontWeight.w700,
                  color: p.titleColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!tiene) {
      return EstudianteSurfaceCard(
        highlighted: true,
        accentOverride: const Color(0xFFF59E0B),
        margin: EdgeInsets.zero,
        child: Row(
          children: [
            const EstudianteIconBox(
              icon: Icons.schedule_rounded,
              color: Color(0xFFF59E0B),
              size: 38,
              iconSize: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Todavía no fue calificada por el docente.',
                style: TextStyle(
                  fontSize: 13.2,
                  fontWeight: FontWeight.w700,
                  color: p.titleColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return EstudianteSurfaceCard(
      highlighted: true,
      accentOverride: color,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${tarea.puntajeObtenido!.toStringAsFixed(1)} / ${tarea.puntajeMaximo.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              if (tarea.notaSobre100 != null) ...[
                const SizedBox(width: 8),
                EstudianteBadgePill(
                  label: '${tarea.notaSobre100!.toStringAsFixed(0)}%',
                  color: color,
                ),
              ],
            ],
          ),
          if (tarea.observacionDocente != null &&
              tarea.observacionDocente!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Observación del docente:',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: p.subtitleColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tarea.observacionDocente!,
              style: TextStyle(
                fontSize: 13.2,
                height: 1.45,
                color: p.titleColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EntregaPlataformaSection extends StatefulWidget {
  const _EntregaPlataformaSection({required this.tarea});
  final TareaEstudiante tarea;

  @override
  State<_EntregaPlataformaSection> createState() =>
      _EntregaPlataformaSectionState();
}

class _EntregaPlataformaSectionState extends State<_EntregaPlataformaSection> {
  String? _archivoPath;
  String? _archivoNombre;
  int? _archivoTamano;
  bool _esPdfSeleccionado = false;
  late final TextEditingController _comentarioCtrl;
  bool _subiendo = false;

  @override
  void initState() {
    super.initState();
    _comentarioCtrl = TextEditingController(
      text: widget.tarea.entregaComentario ?? '',
    );
  }

  @override
  void dispose() {
    _comentarioCtrl.dispose();
    super.dispose();
  }

  String _formatTamano(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _seleccionarImagen(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(source: source, imageQuality: 85);
      if (xFile == null) return;
      final size = await File(xFile.path).length();
      if (!mounted) return;
      setState(() {
        _archivoPath = xFile.path;
        _archivoNombre = xFile.name;
        _archivoTamano = size;
        _esPdfSeleccionado = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo seleccionar la imagen: $e'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  Future<void> _seleccionarPdf() async {
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result == null || result.path == null) return;
      final path = result.path!;
      final size = await File(path).length();
      if (!mounted) return;
      setState(() {
        _archivoPath = path;
        _archivoNombre = result.name;
        _archivoTamano = size;
        _esPdfSeleccionado = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo seleccionar el archivo PDF: $e'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  void _quitarSeleccion() {
    setState(() {
      _archivoPath = null;
      _archivoNombre = null;
      _archivoTamano = null;
      _esPdfSeleccionado = false;
    });
  }

  Future<void> _abrirArchivoEntregado(ArchivoEntregaTarea archivo) async {
    if (archivo.esImagen) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ImageViewerScreen(
            url: archivo.url,
            titulo: archivo.nombre ?? widget.tarea.evaluacionNombre,
          ),
        ),
      );
      return;
    }
    if (archivo.esPdf) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            url: archivo.url,
            titulo: archivo.nombre ?? widget.tarea.evaluacionNombre,
          ),
        ),
      );
      return;
    }
    await abrirMaterial(
      context,
      url: archivo.url,
      titulo: archivo.nombre ?? widget.tarea.evaluacionNombre,
      tipoMime: archivo.tipo,
    );
  }

  Future<void> _subirEntrega() async {
    if (_archivoPath == null || _archivoNombre == null) return;
    setState(() => _subiendo = true);
    try {
      await EstudianteService.subirEntregaTarea(
        evaluacionId: widget.tarea.evaluacionId,
        filePath: _archivoPath!,
        fileName: _archivoNombre!,
        comentario: _comentarioCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Entrega subida correctamente!'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
      Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      final msg = data is Map && data['message'] != null
          ? data['message'].toString()
          : (e.message ?? 'Error al subir la entrega');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al subir la entrega: $e'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final tarea = widget.tarea;
    final puedeSubir = tarea.puntajeObtenido == null && !tarea.estaAusente;
    final borderColor = p.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : p.accent.withValues(alpha: 0.16);
    const successColor = Color(0xFF10B981);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tarea.tieneEntregaArchivo) ...[
          EstudianteSurfaceCard(
            highlighted: true,
            accentOverride: successColor,
            margin: EdgeInsets.only(bottom: puedeSubir ? 12 : 0),
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const EstudianteIconBox(
                      icon: Icons.cloud_done_rounded,
                      color: successColor,
                      size: 38,
                      iconSize: 20,
                      borderRadius: 11,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Entrega registrada',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: p.titleColor,
                            ),
                          ),
                          if (tarea.entregaFecha != null &&
                              tarea.entregaFecha!.trim().isNotEmpty)
                            Text(
                              tarea.entregaFecha!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.8,
                                color: p.subtitleColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (tarea.entregaComentario != null &&
                    tarea.entregaComentario!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    tarea.entregaComentario!,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: p.subtitleColor,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                ...tarea.archivosEntregados.map((archivo) {
                  final esPdf = archivo.esPdf;
                  final esImg = archivo.esImagen;
                  final iconColor = esPdf
                      ? const Color(0xFFEF4444)
                      : (esImg ? p.accent : p.subtitleColor);
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Material(
                      color: p.bgColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: borderColor),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _abrirArchivoEntregado(archivo),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              EstudianteIconBox(
                                icon: esPdf
                                    ? Icons.picture_as_pdf_rounded
                                    : (esImg
                                        ? Icons.image_rounded
                                        : Icons.insert_drive_file_rounded),
                                color: iconColor,
                                size: 34,
                                iconSize: 18,
                                borderRadius: 9,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      archivo.nombre ??
                                          (esPdf
                                              ? 'Documento PDF'
                                              : 'Archivo adjunto'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: p.titleColor,
                                      ),
                                    ),
                                    if (archivo.tamano != null)
                                      Text(
                                        _formatTamano(archivo.tamano!),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: p.subtitleColor,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              EstudianteChevronCircle(
                                color: iconColor,
                                size: 28,
                                iconSize: 17,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
        if (puedeSubir)
          EstudianteSurfaceCard(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tarea.tieneEntregaArchivo
                      ? 'Puedes reemplazar tu archivo mientras la tarea no sea calificada.'
                      : 'Sube una foto o documento PDF con tu tarea resuelta.',
                  style: TextStyle(
                    fontSize: 12.6,
                    height: 1.35,
                    color: p.subtitleColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _PickOptionButton(
                        icon: Icons.camera_alt_outlined,
                        label: 'Cámara',
                        onTap: _subiendo
                            ? null
                            : () => _seleccionarImagen(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PickOptionButton(
                        icon: Icons.photo_library_outlined,
                        label: 'Galería',
                        onTap: _subiendo
                            ? null
                            : () => _seleccionarImagen(ImageSource.gallery),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PickOptionButton(
                        icon: Icons.picture_as_pdf_outlined,
                        label: 'PDF',
                        color: const Color(0xFFEF4444),
                        onTap: _subiendo ? null : _seleccionarPdf,
                      ),
                    ),
                  ],
                ),
                if (_archivoPath != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.bgColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (_esPdfSeleccionado
                                ? const Color(0xFFEF4444)
                                : p.accent)
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (_esPdfSeleccionado)
                          const EstudianteIconBox(
                            icon: Icons.picture_as_pdf_rounded,
                            color: Color(0xFFEF4444),
                            size: 46,
                            iconSize: 24,
                            borderRadius: 10,
                          )
                        else
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(_archivoPath!),
                              width: 46,
                              height: 46,
                              fit: BoxFit.cover,
                            ),
                          ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _archivoNombre ?? 'Archivo seleccionado',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: p.titleColor,
                                ),
                              ),
                              if (_archivoTamano != null)
                                Text(
                                  _formatTamano(_archivoTamano!),
                                  style: TextStyle(
                                    fontSize: 11.2,
                                    color: p.subtitleColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Quitar archivo',
                          onPressed: _subiendo ? null : _quitarSeleccion,
                          icon: Icon(
                            Icons.close_rounded,
                            size: 19,
                            color: p.subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _comentarioCtrl,
                  maxLines: 2,
                  minLines: 1,
                  enabled: !_subiendo,
                  style: TextStyle(fontSize: 13.2, color: p.titleColor),
                  decoration: InputDecoration(
                    hintText: 'Comentario opcional para el docente...',
                    hintStyle: TextStyle(
                      fontSize: 12.2,
                      color: p.subtitleColor.withValues(alpha: 0.7),
                    ),
                    filled: true,
                    fillColor: p.bgColor,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: p.accent, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.isDark ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: (_archivoPath == null || _subiendo)
                        ? null
                        : _subirEntrega,
                    icon: _subiendo
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.isDark ? Colors.black : Colors.white,
                            ),
                          )
                        : const Icon(Icons.cloud_upload_rounded, size: 19),
                    label: Text(
                      _subiendo
                          ? 'Subiendo entrega...'
                          : (tarea.tieneEntregaArchivo
                              ? 'Actualizar entrega'
                              : 'Enviar entrega'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PickOptionButton extends StatelessWidget {
  const _PickOptionButton({
    required this.icon,
    required this.label,
    this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final effectiveColor = color ?? p.accent;
    final fg = p.isDark
        ? Color.lerp(effectiveColor, Colors.white, 0.25)!
        : (color ?? p.accentDark);

    return Material(
      color: effectiveColor.withValues(alpha: p.isDark ? 0.14 : 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: effectiveColor.withValues(alpha: p.isDark ? 0.30 : 0.22),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 21, color: fg),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AutoevaluacionForm extends StatefulWidget {
  const _AutoevaluacionForm({required this.tarea});
  final TareaEstudiante tarea;

  @override
  State<_AutoevaluacionForm> createState() => _AutoevaluacionFormState();
}

class _AutoevaluacionFormState extends State<_AutoevaluacionForm> {
  int? _puntaje;
  late final List<String> _preguntas;
  late final List<TextEditingController> _respuestaCtrls;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    if (widget.tarea.puntajeObtenido != null) {
      _puntaje = widget.tarea.puntajeObtenido!.round().clamp(1, 5);
    }

    _preguntas = extraerPreguntasAutoevaluacion(widget.tarea.instrucciones);
    final previas = List<String>.filled(_preguntas.length, '');

    final obs = widget.tarea.observacionDocente;
    if (obs != null && obs.trim().isNotEmpty) {
      final mA = RegExp(r'• Aprendizaje:\s*([^\n]+)').firstMatch(obs);
      final mD = RegExp(r'• Dificultades:\s*([^\n]+)').firstMatch(obs);
      final mM = RegExp(r'• Metas:\s*([^\n]+)').firstMatch(obs);
      if (mA != null || mD != null || mM != null) {
        if (mA != null && previas.isNotEmpty) {
          previas[0] = mA.group(1)?.trim() ?? '';
        }
        if (mD != null && previas.length >= 2) {
          previas[1] = mD.group(1)?.trim() ?? '';
        }
        if (mM != null && previas.length >= 3) {
          final rawMetas = mM.group(1)?.trim() ?? '';
          if (previas.length > 3 && rawMetas.contains(' | ')) {
            final partes = rawMetas.split(' | ');
            for (var i = 0; i < partes.length && (2 + i) < previas.length; i++) {
              previas[2 + i] = partes[i].trim();
            }
          } else {
            previas[2] = rawMetas;
          }
        }
      } else if (previas.isNotEmpty) {
        previas[0] = obs.trim();
      }
    }

    _respuestaCtrls = previas
        .map((texto) => TextEditingController(text: texto))
        .toList();
  }

  @override
  void dispose() {
    for (final ctrl in _respuestaCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_puntaje == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Por favor, selecciona un nivel de autoevaluación (1 al 5).',
          ),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    if (_respuestaCtrls.any((c) => c.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, responde todas las preguntas de reflexión.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final respuestasLimpias =
          _respuestaCtrls.map((c) => c.text.trim()).toList();
      final respuestasMap = <String, String>{
        'aprendizajes':
            respuestasLimpias.isNotEmpty ? respuestasLimpias[0] : '',
        'dificultades':
            respuestasLimpias.length >= 2 ? respuestasLimpias[1] : '',
        'metas': respuestasLimpias.length == 3
            ? respuestasLimpias[2]
            : (respuestasLimpias.length > 3
                ? respuestasLimpias.sublist(2).join(' | ')
                : ''),
      };
      for (var i = 3; i < respuestasLimpias.length; i++) {
        respuestasMap['pregunta_${i + 1}'] = respuestasLimpias[i];
      }

      final reflexionBuffer = StringBuffer();
      for (var i = 0; i < _preguntas.length; i++) {
        if (i > 0) reflexionBuffer.writeln();
        reflexionBuffer.write('${i + 1}. ${_preguntas[i]}: ${respuestasLimpias[i]}');
      }

      await EstudianteService.enviarAutoevaluacion(
        evaluacionId: widget.tarea.evaluacionId,
        puntaje: _puntaje!.toDouble(),
        respuestas: respuestasMap,
        reflexion: reflexionBuffer.toString(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Autoevaluación registrada correctamente!'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al registrar autoevaluación: $e'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryPurple = Color(0xFF8B5CF6);
    final p = SelectorHijosPalette.of(context);

    final niveles = [
      (
        5,
        '5 pts',
        'Excelente',
        '🌟',
        const Color(0xFF10B981),
        'Cumplí todas mis metas y demostré compromiso total.',
      ),
      (
        4,
        '4 pts',
        'Muy bueno',
        '✨',
        const Color(0xFF3B82F6),
        'Buen desempeño y dedicación constante.',
      ),
      (
        3,
        '3 pts',
        'Aceptable',
        '👍',
        const Color(0xFFF59E0B),
        'Cumplí con lo básico, con esfuerzo regular.',
      ),
      (
        2,
        '2 pts',
        'En desarrollo',
        '⚠️',
        const Color(0xFFEA580C),
        'Me costó cumplir varios objetivos.',
      ),
      (
        1,
        '1 pt',
        'Necesito mejorar',
        '🛑',
        const Color(0xFFEF4444),
        'Poca participación y compromiso personal.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Banner informativo
        EstudianteSurfaceCard(
          highlighted: true,
          accentOverride: primaryPurple,
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const EstudianteIconBox(
                    icon: Icons.psychology_outlined,
                    color: primaryPurple,
                    size: 36,
                    iconSize: 20,
                    borderRadius: 11,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Evaluación Formativa y Reflexiva',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: p.isDark
                            ? Color.lerp(primaryPurple, Colors.white, 0.25)
                            : primaryPurple,
                      ),
                    ),
                  ),
                  if (widget.tarea.puntajeObtenido != null)
                    EstudianteBadgePill(
                      label:
                          'Actual: ${widget.tarea.puntajeObtenido!.toStringAsFixed(0)}/5 pts',
                      color: primaryPurple,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'La autoevaluación equivale al 5% de tu calificación trimestral (sobre 5 puntos según Ley 070). Selecciona tu desempeño honestamente y completa la reflexión.',
                style: TextStyle(
                  fontSize: 12.2,
                  height: 1.4,
                  color: p.subtitleColor,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: _SeccionTitulo('1. Selecciona tu nivel (1 a 5 puntos)'),
        ),
        const SizedBox(height: 8),

        // Opciones de nivel
        ...niveles.map((n) {
          final (pts, badge, titulo, emoji, colorNivel, desc) = n;
          final isSelected = _puntaje == pts;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: isSelected
                  ? Color.alphaBlend(
                      colorNivel.withValues(alpha: p.isDark ? 0.16 : 0.08),
                      p.cardBg,
                    )
                  : p.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isSelected
                      ? colorNivel
                      : (p.isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : p.accent.withValues(alpha: 0.12)),
                  width: isSelected ? 1.8 : 1.0,
                ),
              ),
              child: InkWell(
                onTap: () => setState(() => _puntaje = pts),
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  titulo,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color:
                                        isSelected ? colorNivel : p.titleColor,
                                  ),
                                ),
                                EstudianteBadgePill(
                                  label: badge,
                                  color: colorNivel,
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              desc,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.subtitleColor,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Radio<int>(
                        value: pts,
                        groupValue: _puntaje,
                        activeColor: colorNivel,
                        onChanged: (val) => setState(() => _puntaje = val),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 14),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: _SeccionTitulo('2. Preguntas de reflexión (obligatorias)'),
        ),
        const SizedBox(height: 10),

        for (var i = 0; i < _preguntas.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _campoPregunta(
            key: ValueKey('est_aut_pregunta_$i'),
            numero: '${i + 1}',
            pregunta: _preguntas[i],
            hint: 'Escribe tu respuesta con sinceridad...',
            controller: _respuestaCtrls[i],
          ),
        ],

        const SizedBox(height: 20),

        // Botón de envío
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            onPressed: _guardando ? null : _enviar,
            icon: _guardando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline_rounded, size: 20),
            label: Text(
              _guardando
                  ? 'Guardando...'
                  : (widget.tarea.puntajeObtenido != null
                      ? 'Actualizar mi Autoevaluación'
                      : 'Registrar mi Autoevaluación'),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _campoPregunta({
    Key? key,
    required String numero,
    required String pregunta,
    required String hint,
    required TextEditingController controller,
  }) {
    final p = SelectorHijosPalette.of(context);
    const primaryPurple = Color(0xFF8B5CF6);
    final borderColor = p.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : p.accent.withValues(alpha: 0.16);

    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primaryPurple.withValues(alpha: p.isDark ? 0.22 : 0.14),
                shape: BoxShape.circle,
              ),
              child: Text(
                numero,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.isDark
                      ? Color.lerp(primaryPurple, Colors.white, 0.28)
                      : primaryPurple,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                pregunta,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.8,
                  height: 1.3,
                  color: p.titleColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: 2,
          minLines: 2,
          style: TextStyle(fontSize: 13.2, color: p.titleColor),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 12.2,
              color: p.subtitleColor.withValues(alpha: 0.7),
            ),
            filled: true,
            fillColor: p.cardBg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primaryPurple, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
