import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../models/examen_virtual.dart';
import '../../../services/examen_virtual_service.dart';
import 'widgets/estudiante_module_ui.dart';

class RendirExamenScreen extends StatefulWidget {
  const RendirExamenScreen({
    super.key,
    required this.evaluacionId,
    required this.evaluacionNombre,
  });

  final int evaluacionId;
  final String evaluacionNombre;

  @override
  State<RendirExamenScreen> createState() => _RendirExamenScreenState();
}

class _RendirExamenScreenState extends State<RendirExamenScreen> {
  bool _cargando = true;
  String? _error;
  IniciarExamenResponse? _datosExamen;

  int _indicePregunta = 0;
  final Map<int, bool> _marcadasParaRevisar = {};
  final Map<int, int?> _respuestasOpcion = {};
  final Map<int, String> _respuestasTexto = {};
  final Map<int, String?> _archivosUrl = {};

  final Map<int, TextEditingController> _textControllers = {};
  final Map<int, Timer> _debounceTimers = {};

  // Temporizador regresivo
  Timer? _relojTimer;
  int? _segundosRestantes;
  bool _enviandoEntrega = false;
  bool _subiendoArchivo = false;
  bool _guardandoAutosave = false;

  bool _examenFinalizado = false;
  IntentoExamenEstudiante? _intentoFinalizado;

  @override
  void initState() {
    super.initState();
    _iniciarExamen();
  }

  @override
  void dispose() {
    _relojTimer?.cancel();
    for (final timer in _debounceTimers.values) {
      timer.cancel();
    }
    for (final controller in _textControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _iniciarExamen() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final res = await ExamenVirtualService.iniciarIntento(widget.evaluacionId);
      if (!mounted) return;

      // Precargar respuestas previas
      for (final r in res.respuestas) {
        if (r.respuestaOpcion != null) {
          _respuestasOpcion[r.preguntaId] = r.respuestaOpcion;
        }
        if (r.respuestaTexto != null) {
          _respuestasTexto[r.preguntaId] = r.respuestaTexto!;
          _textControllers[r.preguntaId] = TextEditingController(text: r.respuestaTexto);
        }
        if (r.archivoUrl != null) {
          _archivosUrl[r.preguntaId] = r.archivoUrl;
        }
      }

      setState(() {
        _datosExamen = res;
        _cargando = false;
        if (res.segundosRestantes != null) {
          _segundosRestantes = res.segundosRestantes;
        }
        if (res.yaFinalizado && res.intento != null) {
          _examenFinalizado = true;
          _intentoFinalizado = res.intento;
        }
      });

      if (!_examenFinalizado && _segundosRestantes != null && _segundosRestantes! > 0) {
        _iniciarReloj();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception:', '').trim();
        _cargando = false;
      });
    }
  }

  void _iniciarReloj() {
    _relojTimer?.cancel();
    _relojTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_segundosRestantes == null || _segundosRestantes! <= 0) {
        timer.cancel();
        _autoEntregarPorTiempoExpirado();
        return;
      }
      setState(() {
        _segundosRestantes = _segundosRestantes! - 1;
      });
    });
  }

  Future<void> _autoEntregarPorTiempoExpirado() async {
    if (_examenFinalizado || _enviandoEntrega) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⏳ El tiempo del examen ha expirado. Enviando tu evaluación...'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 4),
      ),
    );
    await _entregarExamen(esAutoEntrega: true);
  }

  RespuestaExamenEstudiante? _obtenerRespuesta(int preguntaId) {
    if (_datosExamen == null) return null;
    return _datosExamen!.respuestas.firstWhere(
      (r) => r.preguntaId == preguntaId,
      orElse: () => RespuestaExamenEstudiante(id: 0, preguntaId: preguntaId),
    );
  }

  Future<void> _guardarOpcion(int preguntaId, int opcionIndex) async {
    setState(() {
      _respuestasOpcion[preguntaId] = opcionIndex;
      _guardandoAutosave = true;
    });

    final resp = _obtenerRespuesta(preguntaId);
    final intentoId = _datosExamen?.intento?.id;
    if (resp != null && intentoId != null) {
      try {
        await ExamenVirtualService.guardarRespuesta(
          respuestaId: resp.id,
          intentoId: intentoId,
          preguntaId: preguntaId,
          respuestaOpcion: opcionIndex,
        );
      } catch (e) {
        debugPrint('Error en autosave de opción: $e');
      }
    }

    if (mounted) {
      setState(() {
        _guardandoAutosave = false;
      });
    }
  }

  void _guardarTextoDebounced(int preguntaId, String texto) {
    _respuestasTexto[preguntaId] = texto;

    _debounceTimers[preguntaId]?.cancel();
    _debounceTimers[preguntaId] = Timer(const Duration(milliseconds: 500), () async {
      final resp = _obtenerRespuesta(preguntaId);
      final intentoId = _datosExamen?.intento?.id;
      if (resp != null && intentoId != null) {
        if (mounted) setState(() => _guardandoAutosave = true);
        try {
          await ExamenVirtualService.guardarRespuesta(
            respuestaId: resp.id,
            intentoId: intentoId,
            preguntaId: preguntaId,
            respuestaTexto: texto,
          );
        } catch (e) {
          debugPrint('Error en autosave de texto: $e');
        }
        if (mounted) setState(() => _guardandoAutosave = false);
      }
    });
  }

  Future<void> _adjuntarArchivo(int preguntaId) async {
    final resp = _obtenerRespuesta(preguntaId);
    if (resp == null || resp.id == 0) return;

    final p = SelectorHijosPalette.of(context);
    final opcion = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: p.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
            children: [
              ListTile(
                leading: EstudianteIconBox(
                  icon: Icons.camera_alt_outlined,
                  color: p.accent,
                  size: 38,
                  iconSize: 20,
                  borderRadius: 11,
                ),
                title: Text(
                  'Tomar foto con cámara',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: p.titleColor,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, 'camara'),
              ),
              ListTile(
                leading: EstudianteIconBox(
                  icon: Icons.photo_library_outlined,
                  color: p.accent,
                  size: 38,
                  iconSize: 20,
                  borderRadius: 11,
                ),
                title: Text(
                  'Elegir de galería',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: p.titleColor,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, 'galeria'),
              ),
              ListTile(
                leading: const EstudianteIconBox(
                  icon: Icons.attach_file_outlined,
                  color: Color(0xFFF97316),
                  size: 38,
                  iconSize: 20,
                  borderRadius: 11,
                ),
                title: Text(
                  'Seleccionar archivo PDF',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: p.titleColor,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, 'pdf'),
              ),
            ],
          ),
        ),
      ),
    );

    if (opcion == null) return;

    String? rutaArchivo;
    String? nombreArchivo;

    if (opcion == 'camara' || opcion == 'galeria') {
      final picker = ImagePicker();
      final source = opcion == 'camara' ? ImageSource.camera : ImageSource.gallery;
      final xFile = await picker.pickImage(source: source, imageQuality: 85);
      if (xFile != null) {
        rutaArchivo = xFile.path;
        nombreArchivo = xFile.name;
      }
    } else if (opcion == 'pdf') {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.path != null) {
        rutaArchivo = result.path!;
        nombreArchivo = result.name;
      }
    }

    if (rutaArchivo == null || nombreArchivo == null) return;

    setState(() => _subiendoArchivo = true);
    try {
      final res = await ExamenVirtualService.subirArchivoRespuesta(
        respuestaId: resp.id,
        filePath: rutaArchivo,
        fileName: nombreArchivo,
      );

      final url = res['archivo_url']?.toString();
      if (url != null) {
        setState(() {
          _archivosUrl[preguntaId] = url;
          resp.archivoUrl = url;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Archivo adjuntado correctamente ✓')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al subir archivo: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _subiendoArchivo = false);
    }
  }

  Future<void> _entregarExamen({bool esAutoEntrega = false}) async {
    final intentoId = _datosExamen?.intento?.id;
    if (intentoId == null) return;

    setState(() => _enviandoEntrega = true);
    try {
      final intentoEntregado = await ExamenVirtualService.entregarIntento(intentoId);
      _relojTimer?.cancel();

      if (!mounted) return;
      setState(() {
        _examenFinalizado = true;
        _intentoFinalizado = intentoEntregado;
        _enviandoEntrega = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _enviandoEntrega = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al entregar el examen: ${e.toString().replaceAll('Exception:', '').trim()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _confirmarEntrega() {
    final total = _datosExamen?.preguntas.length ?? 0;
    int respondidas = 0;
    for (final p in _datosExamen?.preguntas ?? []) {
      if (_respuestasOpcion.containsKey(p.id) ||
          (_respuestasTexto[p.id]?.trim().isNotEmpty ?? false) ||
          _archivosUrl.containsKey(p.id)) {
        respondidas++;
      }
    }
    final sinResponder = total - respondidas;
    final enRevision = _marcadasParaRevisar.values.where((v) => v).length;

    final p = SelectorHijosPalette.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            EstudianteIconBox(
              icon: Icons.assignment_turned_in_outlined,
              color: p.accent,
              size: 36,
              iconSize: 19,
              borderRadius: 10,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '¿Entregar Examen?',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: p.titleColor,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Has respondido $respondidas de $total preguntas.',
              style: TextStyle(color: p.titleColor, fontWeight: FontWeight.w600),
            ),
            if (sinResponder > 0) ...[
              const SizedBox(height: 8),
              Text(
                '⚠️ Tienes $sinResponder pregunta(s) sin responder.',
                style: const TextStyle(
                  color: Color(0xFFF59E0B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            if (enRevision > 0) ...[
              const SizedBox(height: 6),
              Text(
                '📌 Tienes $enRevision pregunta(s) marcadas para revisar.',
                style: TextStyle(color: p.subtitleColor),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Una vez entregado, no podrás modificar tus respuestas. ¿Deseas finalizar?',
              style: TextStyle(fontSize: 13, color: p.subtitleColor),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Seguir respondiendo',
              style: TextStyle(color: p.subtitleColor),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _entregarExamen();
            },
            child: const Text(
              'Sí, Entregar Examen',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  String _formatearTiempo(int seg) {
    if (seg < 0) return '00:00';
    final horas = seg ~/ 3600;
    final minutos = (seg % 3600) ~/ 60;
    final segundos = seg % 60;

    if (horas > 0) {
      return '${horas.toString().padLeft(2, '0')}:${minutos.toString().padLeft(2, '0')}:${segundos.toString().padLeft(2, '0')}';
    }
    return '${minutos.toString().padLeft(2, '0')}:${segundos.toString().padLeft(2, '0')}';
  }

  bool _estaRespondida(int preguntaId) {
    return _respuestasOpcion.containsKey(preguntaId) ||
        (_respuestasTexto[preguntaId]?.trim().isNotEmpty ?? false) ||
        _archivosUrl.containsKey(preguntaId);
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    // Protección de salida accidental
    return PopScope(
      canPop: _examenFinalizado || _error != null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: p.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Text(
              '¿Salir del examen?',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: p.titleColor,
              ),
            ),
            content: Text(
              'Tu examen sigue en curso y el tiempo continuará corriendo. Podrás volver a entrar mientras no expire el plazo.',
              style: TextStyle(color: p.subtitleColor),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'Quedarme',
                  style: TextStyle(color: p.isDark ? p.accent : p.accentDark),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Salir',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
      },
      child: Scaffold(
        backgroundColor: p.bgColor,
        body: SubtleWavesBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                PadreModuleTopBar(
                  titulo: widget.evaluacionNombre,
                  subtitulo: _examenFinalizado
                      ? 'Resultado del examen'
                      : 'Examen virtual en línea',
                  onBack: () => Navigator.of(context).maybePop(),
                  actions: [
                    if (!_cargando &&
                        !_examenFinalizado &&
                        _segundosRestantes != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: EstudianteBadgePill(
                          label: _formatearTiempo(_segundosRestantes!),
                          icon: Icons.timer_outlined,
                          color: _segundosRestantes! < 300
                              ? const Color(0xFFEF4444)
                              : p.accent,
                          monospace: true,
                        ),
                      ),
                    if (!_cargando && !_examenFinalizado)
                      IconButton(
                        tooltip: 'Entregar examen',
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Color(0xFF10B981),
                        ),
                        onPressed: _enviandoEntrega ? null : _confirmarEntrega,
                      ),
                  ],
                ),
                Expanded(child: _buildContenido(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContenido(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    if (_cargando) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: p.accent),
            const SizedBox(height: 16),
            Text(
              'Cargando examen virtual...',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: p.titleColor,
              ),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return SelectorHijosStateCard(
        icon: Icons.error_outline_rounded,
        mensaje: _error!,
        onRetry: _iniciarExamen,
      );
    }

    if (_examenFinalizado) {
      return _buildVistaExamenFinalizado(context);
    }

    final preguntas = _datosExamen?.preguntas ?? [];
    if (preguntas.isEmpty) {
      return const SelectorHijosStateCard(
        icon: Icons.quiz_outlined,
        mensaje: 'No hay preguntas configuradas en este examen.',
      );
    }

    final preguntaActual = preguntas[_indicePregunta];
    final esMarcada = _marcadasParaRevisar[preguntaActual.id] ?? false;

    return Column(
      children: [
        // ── BARRA SUPERIOR: Autosave + Preguntas chips ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: BoxDecoration(
              color: p.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: p.isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : p.accent.withValues(alpha: 0.14),
              ),
              boxShadow: [
                BoxShadow(
                  color: p.isDark
                      ? Colors.black.withValues(alpha: 0.30)
                      : p.accent.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pregunta ${_indicePregunta + 1} de ${preguntas.length}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: p.titleColor,
                      ),
                    ),
                    Row(
                      children: [
                        if (_guardandoAutosave) ...[
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Guardando...',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.subtitleColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ] else ...[
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: Color(0xFF10B981),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Guardado',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.subtitleColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: preguntas.length,
                    itemBuilder: (context, i) {
                      final preg = preguntas[i];
                      final activa = i == _indicePregunta;
                      final respondida = _estaRespondida(preg.id);
                      final marcada = _marcadasParaRevisar[preg.id] ?? false;

                      Color bg = p.bgColor;
                      Color fg = p.subtitleColor;
                      Color border = p.isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : p.accent.withValues(alpha: 0.18);

                      if (activa) {
                        bg = p.accent;
                        fg = p.isDark ? Colors.black : Colors.white;
                        border = p.accent;
                      } else if (marcada) {
                        const amber = Color(0xFFF59E0B);
                        bg = amber.withValues(alpha: p.isDark ? 0.22 : 0.16);
                        fg = p.isDark
                            ? Color.lerp(amber, Colors.white, 0.28)!
                            : Color.lerp(amber, Colors.black, 0.22)!;
                        border = amber.withValues(alpha: 0.45);
                      } else if (respondida) {
                        const green = Color(0xFF10B981);
                        bg = green.withValues(alpha: p.isDark ? 0.20 : 0.14);
                        fg = p.isDark
                            ? Color.lerp(green, Colors.white, 0.28)!
                            : Color.lerp(green, Colors.black, 0.18)!;
                        border = green.withValues(alpha: 0.40);
                      }

                      return GestureDetector(
                        onTap: () => setState(() => _indicePregunta = i),
                        child: Container(
                          width: 38,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: border,
                              width: activa ? 1.8 : 1.0,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: fg,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── TARJETA DE PREGUNTA ──
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              EstudianteSurfaceCard(
                padding: const EdgeInsets.all(18),
                borderRadius: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: EstudianteBadgePill(
                            label: preguntaActual.tipo.label,
                            color: Color(preguntaActual.tipo.colorHex),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            EstudianteBadgePill(
                              label:
                                  '${preguntaActual.puntos.toStringAsFixed(0)} pts',
                              color: const Color(0xFFF59E0B),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: esMarcada
                                  ? 'Desmarcar revisión'
                                  : 'Marcar para revisar',
                              icon: Icon(
                                esMarcada
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                color: esMarcada
                                    ? const Color(0xFFF59E0B)
                                    : p.subtitleColor,
                              ),
                              onPressed: () {
                                setState(() {
                                  _marcadasParaRevisar[preguntaActual.id] =
                                      !esMarcada;
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      preguntaActual.pregunta,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17.5,
                        height: 1.35,
                        color: p.titleColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),

              // Respuestas según tipo
              _buildSelectorRespuesta(context, preguntaActual),
            ],
          ),
        ),

        // ── BARRA INFERIOR DE NAVEGACIÓN ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: p.cardBg,
            border: Border(
              top: BorderSide(
                color: p.isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : p.accent.withValues(alpha: 0.14),
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.titleColor,
                  side: BorderSide(
                    color: p.isDark
                        ? Colors.white.withValues(alpha: 0.18)
                        : p.accent.withValues(alpha: 0.25),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _indicePregunta > 0
                    ? () => setState(() => _indicePregunta--)
                    : null,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text(
                  'Anterior',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (_indicePregunta < preguntas.length - 1)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.isDark ? Colors.black : Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => setState(() => _indicePregunta++),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text(
                    'Siguiente',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                )
              else
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _enviandoEntrega ? null : _confirmarEntrega,
                  icon: _enviandoEntrega
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 16),
                  label: const Text(
                    'Finalizar Examen',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelectorRespuesta(
    BuildContext context,
    PreguntaExamen pregunta,
  ) {
    final p = SelectorHijosPalette.of(context);
    final fieldBorder = p.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : p.accent.withValues(alpha: 0.18);

    switch (pregunta.tipo) {
      case TipoPreguntaExamen.opcionMultiple:
        return Column(
          children: List.generate(pregunta.opciones.length, (idx) {
            final opcionTexto = pregunta.opciones[idx];
            final seleccionada = _respuestasOpcion[pregunta.id] == idx;
            final letra = String.fromCharCode(65 + idx); // A, B, C, D...

            return EstudianteSurfaceCard(
              highlighted: seleccionada,
              accentOverride: p.accent,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              margin: const EdgeInsets.only(bottom: 10),
              borderRadius: 16,
              onTap: () => _guardarOpcion(pregunta.id, idx),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: seleccionada
                        ? p.accent
                        : p.accent.withValues(alpha: p.isDark ? 0.16 : 0.12),
                    child: Text(
                      letra,
                      style: TextStyle(
                        color: seleccionada
                            ? (p.isDark ? Colors.black : Colors.white)
                            : (p.isDark ? p.accent : p.accentDark),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      opcionTexto,
                      style: TextStyle(
                        fontWeight:
                            seleccionada ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 14.5,
                        color: p.titleColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    seleccionada
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: seleccionada ? p.accent : p.subtitleColor,
                    size: 22,
                  ),
                ],
              ),
            );
          }),
        );

      case TipoPreguntaExamen.verdaderoFalso:
        final sel = _respuestasOpcion[pregunta.id];
        return Row(
          children: [
            Expanded(
              child: _BotonVerdaderoFalso(
                label: 'Verdadero',
                icono: Icons.check_circle_outline_rounded,
                color: const Color(0xFF10B981),
                seleccionado: sel == 0,
                onTap: () => _guardarOpcion(pregunta.id, 0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BotonVerdaderoFalso(
                label: 'Falso',
                icono: Icons.cancel_outlined,
                color: const Color(0xFFEF4444),
                seleccionado: sel == 1,
                onTap: () => _guardarOpcion(pregunta.id, 1),
              ),
            ),
          ],
        );

      case TipoPreguntaExamen.respuestaCorta:
        final controller = _textControllers.putIfAbsent(
          pregunta.id,
          () => TextEditingController(text: _respuestasTexto[pregunta.id] ?? ''),
        );

        return TextField(
          controller: controller,
          onChanged: (txt) => _guardarTextoDebounced(pregunta.id, txt),
          style: TextStyle(color: p.titleColor, fontSize: 14.5),
          decoration: InputDecoration(
            hintText: 'Escribe tu respuesta corta...',
            hintStyle: TextStyle(color: p.subtitleColor.withValues(alpha: 0.7)),
            filled: true,
            fillColor: p.cardBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: fieldBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: fieldBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: p.accent, width: 1.5),
            ),
          ),
        );

      case TipoPreguntaExamen.desarrollo:
        final controller = _textControllers.putIfAbsent(
          pregunta.id,
          () => TextEditingController(text: _respuestasTexto[pregunta.id] ?? ''),
        );

        final archivoUrl = _archivosUrl[pregunta.id];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              minLines: 4,
              maxLines: 8,
              onChanged: (txt) => _guardarTextoDebounced(pregunta.id, txt),
              style: TextStyle(color: p.titleColor, fontSize: 14.5),
              decoration: InputDecoration(
                hintText: 'Explica o desarrolla tu respuesta detalladamente...',
                hintStyle:
                    TextStyle(color: p.subtitleColor.withValues(alpha: 0.7)),
                filled: true,
                fillColor: p.cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: fieldBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: fieldBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: p.accent, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Adjunto opcional o requerido
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.isDark ? p.accent : p.accentDark,
                    side: BorderSide(
                      color: p.accent.withValues(alpha: p.isDark ? 0.35 : 0.28),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _subiendoArchivo
                      ? null
                      : () => _adjuntarArchivo(pregunta.id),
                  icon: _subiendoArchivo
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.accent,
                          ),
                        )
                      : const Icon(Icons.attach_file_rounded, size: 18),
                  label: Text(
                    archivoUrl != null
                        ? 'Cambiar archivo adjunto'
                        : 'Adjuntar foto o archivo',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (pregunta.requiereArchivo)
                  const Text(
                    '*(Requerido)',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            if (archivoUrl != null) ...[
              const SizedBox(height: 10),
              EstudianteSurfaceCard(
                highlighted: true,
                accentOverride: const Color(0xFF10B981),
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF10B981),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Archivo adjuntado con éxito',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: p.titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
    }
  }

  Widget _buildVistaExamenFinalizado(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final intento = _intentoFinalizado;
    final evaluacion = _datosExamen;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: EstudianteSurfaceCard(
          highlighted: true,
          accentOverride: const Color(0xFF10B981),
          borderRadius: 24,
          padding: const EdgeInsets.all(24),
          margin: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.task_alt_rounded,
                  color: Color(0xFF10B981),
                  size: 46,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '¡Examen Finalizado!',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  color: p.titleColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Has completado tu entrega de ${widget.evaluacionNombre}.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: p.subtitleColor),
              ),
              const SizedBox(height: 22),

              if (intento?.puntajeObtenido != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: p.bgColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.28),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Puntaje obtenido',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.subtitleColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${intento!.puntajeObtenido!.toStringAsFixed(1)} / ${(evaluacion?.puntajeMaximo ?? 100).toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 28,
                          color: Color(0xFF10B981),
                        ),
                      ),
                      if (!intento.calificadoCompleto) ...[
                        const SizedBox(height: 8),
                        Text(
                          'El docente revisará las preguntas de desarrollo para el puntaje final.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.isDark
                                ? Color.lerp(
                                    const Color(0xFFF59E0B),
                                    Colors.white,
                                    0.25,
                                  )
                                : const Color(0xFFB45309),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
              ],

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
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text(
                    'Volver a Mis Tareas',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonVerdaderoFalso extends StatelessWidget {
  const _BotonVerdaderoFalso({
    required this.label,
    required this.icono,
    required this.color,
    required this.seleccionado,
    required this.onTap,
  });

  final String label;
  final IconData icono;
  final Color color;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Material(
      color: seleccionado
          ? Color.alphaBlend(
              color.withValues(alpha: p.isDark ? 0.16 : 0.10),
              p.cardBg,
            )
          : p.cardBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: seleccionado
                  ? color
                  : (p.isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : p.accent.withValues(alpha: 0.14)),
              width: seleccionado ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icono,
                color: seleccionado ? color : p.subtitleColor,
                size: 32,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: seleccionado ? color : p.titleColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
