import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../models/examen_virtual.dart';
import '../../../services/examen_virtual_service.dart';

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

    final opcion = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Tomar foto con cámara'),
              onTap: () => Navigator.pop(ctx, 'camara'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de galería'),
              onTap: () => Navigator.pop(ctx, 'galeria'),
            ),
            ListTile(
              leading: const Icon(Icons.attach_file_outlined),
              title: const Text('Seleccionar archivo PDF'),
              onTap: () => Navigator.pop(ctx, 'pdf'),
            ),
          ],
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
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.files.single.path != null) {
        rutaArchivo = result.files.single.path!;
        nombreArchivo = result.files.single.name;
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

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.assignment_turned_in_outlined, color: Color(0xFF0288D1)),
            SizedBox(width: 8),
            Text('¿Entregar Examen?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Has respondido $respondidas de $total preguntas.'),
            if (sinResponder > 0) ...[
              const SizedBox(height: 8),
              Text(
                '⚠️ Tienes $sinResponder pregunta(s) sin responder.',
                style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
              ),
            ],
            if (enRevision > 0) ...[
              const SizedBox(height: 6),
              Text(
                '📌 Tienes $enRevision pregunta(s) marcadas para revisar.',
                style: TextStyle(color: Colors.amber.shade800),
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Una vez entregado, no podrás modificar tus respuestas. ¿Deseas finalizar?',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Seguir respondiendo'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
            onPressed: () {
              Navigator.pop(ctx);
              _entregarExamen();
            },
            child: const Text('Sí, Entregar Examen', style: TextStyle(fontWeight: FontWeight.bold)),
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
    final theme = Theme.of(context);

    // Protección de salida accidental
    return PopScope(
      canPop: _examenFinalizado || _error != null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('¿Salir del examen?'),
            content: const Text(
              'Tu examen sigue en curso y el tiempo continuará corriendo. Podrás volver a entrar mientras no expire el plazo.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Quedarme'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Salir'),
              ),
            ],
          ),
        );
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.evaluacionNombre, overflow: TextOverflow.ellipsis),
          actions: [
            if (!_cargando && !_examenFinalizado && _segundosRestantes != null) ...[
              Container(
                margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: (_segundosRestantes! < 300)
                      ? Colors.red.withValues(alpha: 0.15)
                      : theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (_segundosRestantes! < 300) ? Colors.red : theme.colorScheme.primary,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 16,
                      color: (_segundosRestantes! < 300) ? Colors.red : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _formatearTiempo(_segundosRestantes!),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: (_segundosRestantes! < 300) ? Colors.red : theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!_cargando && !_examenFinalizado)
              IconButton(
                tooltip: 'Entregar examen',
                icon: const Icon(Icons.send_rounded, color: Color(0xFF10B981)),
                onPressed: _enviandoEntrega ? null : _confirmarEntrega,
              ),
          ],
        ),
        body: _buildContenido(context),
      ),
    );
  }

  Widget _buildContenido(BuildContext context) {
    if (_cargando) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Cargando examen virtual...', style: TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.red, size: 52),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _iniciarExamen,
                icon: const Icon(Icons.refresh),
                label: const Text('Intentar de nuevo'),
              ),
            ],
          ),
        ),
      );
    }

    if (_examenFinalizado) {
      return _buildVistaExamenFinalizado(context);
    }

    final preguntas = _datosExamen?.preguntas ?? [];
    if (preguntas.isEmpty) {
      return const Center(child: Text('No hay preguntas configuradas en este examen.'));
    }

    final preguntaActual = preguntas[_indicePregunta];
    final esMarcada = _marcadasParaRevisar[preguntaActual.id] ?? false;

    return Column(
      children: [
        // ── BARRA SUPERIOR: Autosave + Preguntas chips ──
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          color: Theme.of(context).cardColor,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pregunta ${_indicePregunta + 1} de ${preguntas.length}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  Row(
                    children: [
                      if (_guardandoAutosave) ...[
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 6),
                        const Text('Guardando...', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ] else ...[
                        const Icon(Icons.check_circle, size: 14, color: Colors.green),
                        const SizedBox(width: 4),
                        const Text('Guardado', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: preguntas.length,
                  itemBuilder: (context, i) {
                    final p = preguntas[i];
                    final activa = i == _indicePregunta;
                    final respondida = _estaRespondida(p.id);
                    final marcada = _marcadasParaRevisar[p.id] ?? false;

                    Color bg = Theme.of(context).colorScheme.surfaceContainerHighest;
                    Color fg = Theme.of(context).colorScheme.onSurface;

                    if (activa) {
                      bg = const Color(0xFF0288D1);
                      fg = Colors.white;
                    } else if (marcada) {
                      bg = Colors.amber.shade200;
                      fg = Colors.amber.shade900;
                    } else if (respondida) {
                      bg = const Color(0xFF10B981).withValues(alpha: 0.2);
                      fg = const Color(0xFF10B981);
                    }

                    return GestureDetector(
                      onTap: () => setState(() => _indicePregunta = i),
                      child: Container(
                        width: 38,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(10),
                          border: activa
                              ? Border.all(color: const Color(0xFF0288D1), width: 2)
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(fontWeight: FontWeight.w800, color: fg, fontSize: 13),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // ── TARJETA DE PREGUNTA ──
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(preguntaActual.tipo.colorHex).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      preguntaActual.tipo.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(preguntaActual.tipo.colorHex),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${preguntaActual.puntos.toStringAsFixed(0)} pts',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Colors.amber),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: esMarcada ? 'Desmarcar revisión' : 'Marcar para revisar',
                        icon: Icon(
                          esMarcada ? Icons.bookmark : Icons.bookmark_border,
                          color: esMarcada ? Colors.amber : Colors.grey,
                        ),
                        onPressed: () {
                          setState(() {
                            _marcadasParaRevisar[preguntaActual.id] = !esMarcada;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                preguntaActual.pregunta,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, height: 1.3),
              ),
              const SizedBox(height: 20),

              // Respuestas según tipo
              _buildSelectorRespuesta(context, preguntaActual),
            ],
          ),
        ),

        // ── BARRA INFERIOR DE NAVEGACIÓN ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.2))),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: _indicePregunta > 0
                    ? () => setState(() => _indicePregunta--)
                    : null,
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Anterior'),
              ),
              if (_indicePregunta < preguntas.length - 1)
                FilledButton.icon(
                  onPressed: () => setState(() => _indicePregunta++),
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('Siguiente'),
                )
              else
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                  onPressed: _enviandoEntrega ? null : _confirmarEntrega,
                  icon: _enviandoEntrega
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check, size: 16),
                  label: const Text('Finalizar Examen'),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelectorRespuesta(BuildContext context, PreguntaExamen pregunta) {
    switch (pregunta.tipo) {
      case TipoPreguntaExamen.opcionMultiple:
        return Column(
          children: List.generate(pregunta.opciones.length, (idx) {
            final opcionTexto = pregunta.opciones[idx];
            final seleccionada = _respuestasOpcion[pregunta.id] == idx;
            final letra = String.fromCharCode(65 + idx); // A, B, C, D...

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: seleccionada
                    ? const Color(0xFF0288D1).withValues(alpha: 0.12)
                    : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: seleccionada ? const Color(0xFF0288D1) : Theme.of(context).dividerColor.withValues(alpha: 0.3),
                  width: seleccionada ? 2 : 1,
                ),
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onTap: () => _guardarOpcion(pregunta.id, idx),
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: seleccionada ? const Color(0xFF0288D1) : Colors.grey.shade300,
                  child: Text(
                    letra,
                    style: TextStyle(
                      color: seleccionada ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                title: Text(
                  opcionTexto,
                  style: TextStyle(
                    fontWeight: seleccionada ? FontWeight.w800 : FontWeight.w500,
                    fontSize: 15,
                  ),
                ),
                trailing: Icon(
                  seleccionada ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: seleccionada ? const Color(0xFF0288D1) : Colors.grey,
                  size: 22,
                ),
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
                icono: Icons.check_circle_outline,
                color: const Color(0xFF10B981),
                seleccionado: sel == 0,
                onTap: () => _guardarOpcion(pregunta.id, 0),
              ),
            ),
            const SizedBox(width: 16),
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
          decoration: InputDecoration(
            hintText: 'Escribe tu respuesta corta...',
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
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
              decoration: InputDecoration(
                hintText: 'Explica o desarrolla tu respuesta detalladamente...',
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 16),

            // Adjunto opcional o requerido
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _subiendoArchivo ? null : () => _adjuntarArchivo(pregunta.id),
                  icon: _subiendoArchivo
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.attach_file),
                  label: Text(archivoUrl != null ? 'Cambiar archivo adjunto' : 'Adjuntar foto o archivo'),
                ),
                if (pregunta.requiereArchivo) ...[
                  const SizedBox(width: 8),
                  const Text('*(Requerido)', style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ],
            ),
            if (archivoUrl != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Archivo adjuntado con éxito', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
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
    final intento = _intentoFinalizado;
    final evaluacion = _datosExamen;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.task_alt_rounded, color: Color(0xFF10B981), size: 48),
            ),
            const SizedBox(height: 20),
            const Text(
              '¡Examen Finalizado!',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22),
            ),
            const SizedBox(height: 8),
            Text(
              'Has completado tu entrega de ${widget.evaluacionNombre}.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 24),

            if (intento?.puntajeObtenido != null) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    const Text('Puntaje obtenido:', style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 6),
                    Text(
                      '${intento!.puntajeObtenido!.toStringAsFixed(1)} / ${(evaluacion?.puntajeMaximo ?? 100).toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 28, color: Color(0xFF10B981)),
                    ),
                    if (!intento.calificadoCompleto) ...[
                      const SizedBox(height: 6),
                      const Text(
                        'ℹ️ El docente revisará las preguntas de desarrollo para el puntaje final.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.orange, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            FilledButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Volver a Mis Tareas'),
            ),
          ],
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
    return Material(
      color: seleccionado ? color.withValues(alpha: 0.15) : Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: seleccionado ? color : Theme.of(context).dividerColor.withValues(alpha: 0.3),
              width: seleccionado ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, color: seleccionado ? color : Colors.grey, size: 32),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: seleccionado ? color : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
