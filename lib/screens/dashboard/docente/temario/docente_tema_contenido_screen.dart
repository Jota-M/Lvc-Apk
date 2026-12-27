// lib/screens/dashboard/docente/temario/docente_tema_contenido_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../../models/temario_docente.dart';
import '../../../../services/temario_docente_service.dart';
import '../widgets/docente_module_ui.dart';

class DocenteTemaContenidoScreen extends StatefulWidget {
  const DocenteTemaContenidoScreen({
    super.key,
    required this.temaId,
    required this.temaTitulo,
    required this.numeroTema,
    required this.materiaNombre,
    required this.gradoMateriaId,
  });

  final int temaId;
  final String temaTitulo;
  final int numeroTema;
  final String materiaNombre;
  final int gradoMateriaId;

  @override
  State<DocenteTemaContenidoScreen> createState() => _DocenteTemaContenidoScreenState();
}

class _DocenteTemaContenidoScreenState extends State<DocenteTemaContenidoScreen> {
  TemaCompleto? _tema;
  bool _cargando = true;
  bool _generandoIA = false;
  bool _guardando = false;
  bool _modoEdicion = false;
  final _contenidoCtrl = TextEditingController();

  List<QuizPreguntaDocente>? _quizPreguntas;
  bool _generandoQuiz = false;

  @override
  void initState() {
    super.initState();
    _cargarTema();
  }

  @override
  void dispose() {
    _contenidoCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarTema() async {
    setState(() => _cargando = true);
    try {
      final t = await TemarioDocenteService.obtenerTema(widget.temaId);
      if (mounted) {
        setState(() {
          _tema = t;
          _contenidoCtrl.text = t.contenido ?? '';
          _cargando = false;
        });
      }
      _cargarQuizSilencioso();
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar tema: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _cargarQuizSilencioso() async {
    try {
      final list = await TemarioDocenteService.getQuizTema(widget.temaId);
      if (mounted) setState(() => _quizPreguntas = list);
    } catch (_) {}
  }

  Future<void> _generarContenidoIA({bool forzar = false}) async {
    if (forzar) {
      final conf = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('¿Regenerar con IA?'),
          content: const Text(
            'Se volverá a generar el contenido del tema con Gemini. '
            'Cualquier edición manual que hayas hecho será reemplazada.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7C3AED), foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Regenerar'),
            ),
          ],
        ),
      );
      if (conf != true) return;
    }

    setState(() => _generandoIA = true);
    try {
      final temaActualizado = await TemarioDocenteService.generarContenidoTema(widget.temaId, forzar: forzar);
      if (mounted) {
        setState(() {
          _tema = temaActualizado;
          _contenidoCtrl.text = temaActualizado.contenido ?? '';
          _modoEdicion = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Contenido generado exitosamente con Gemini IA! ✨'),
            backgroundColor: Color(0xFF7C3AED),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al generar con IA: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _generandoIA = false);
    }
  }

  Future<void> _guardarContenidoManual() async {
    setState(() => _guardando = true);
    try {
      final temaActualizado = await TemarioDocenteService.actualizarContenidoTema(
        widget.temaId,
        _contenidoCtrl.text.trim(),
      );
      if (mounted) {
        setState(() {
          _tema = temaActualizado;
          _modoEdicion = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contenido guardado correctamente'), behavior: SnackBarBehavior.floating),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _mostrarModalQuiz() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final theme = Theme.of(ctx);
          final hasContenido = _tema?.contenido != null && _tema!.contenido!.trim().length >= 30;

          return DraggableScrollableSheet(
            initialChildSize: 0.75,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.quiz_rounded, color: Color(0xFF7C3AED), size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Quiz del Tema: ${_tema?.titulo ?? widget.temaTitulo}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Generado automáticamente para evaluación formativa',
                              style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Botón para generar quiz con IA
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7C3AED),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: (_generandoQuiz || !hasContenido)
                          ? null
                          : () async {
                              setModalState(() => _generandoQuiz = true);
                              try {
                                final nuevas = await TemarioDocenteService.generarQuizTema(widget.temaId);
                                setState(() => _quizPreguntas = nuevas);
                                setModalState(() => _generandoQuiz = false);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('¡Quiz generado con éxito! ✨'), backgroundColor: Color(0xFF7C3AED)),
                                );
                              } catch (e) {
                                setModalState(() => _generandoQuiz = false);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error al generar quiz: $e'), backgroundColor: Colors.red),
                                );
                              }
                            },
                      icon: _generandoQuiz
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: Text(
                        _generandoQuiz
                            ? 'Generando preguntas con Gemini...'
                            : (_quizPreguntas != null && _quizPreguntas!.isNotEmpty)
                                ? 'Regenerar Quiz con IA'
                                : 'Generar Quiz con IA (5 Preguntas)',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                    ),
                  ),
                  if (!hasContenido)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        '* Primero genera el contenido del tema para que Gemini pueda formular las preguntas.',
                        style: TextStyle(fontSize: 11, color: Colors.amber),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  // Lista de preguntas
                  Expanded(
                    child: (_quizPreguntas == null || _quizPreguntas!.isEmpty)
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.help_outline_rounded, size: 40, color: Colors.grey),
                                SizedBox(height: 10),
                                Text('Aún no se ha generado el quiz para este tema.', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            itemCount: _quizPreguntas!.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final p = _quizPreguntas![i];
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${i + 1}. ${p.pregunta}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                                    ),
                                    const SizedBox(height: 8),
                                    ...List.generate(p.opciones.length, (opIndex) {
                                      final esCorrecta = opIndex == p.respuestaCorrecta;
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 4),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: esCorrecta
                                              ? Colors.green.withValues(alpha: 0.12)
                                              : Colors.grey.withValues(alpha: 0.05),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: esCorrecta ? Colors.green.withValues(alpha: 0.4) : Colors.transparent,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              esCorrecta ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                              size: 15,
                                              color: esCorrecta ? Colors.green : Colors.grey,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                p.opciones[opIndex],
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: esCorrecta ? FontWeight.bold : FontWeight.normal,
                                                  color: esCorrecta ? Colors.green.shade800 : null,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                    if (p.explicacion != null && p.explicacion!.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        '💡 ${p.explicacion}',
                                        style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withValues(alpha: 0.65), fontStyle: FontStyle.italic),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  bool _vistaPreviaEdicion = false;

  void _insertarFormato({
    required String prefijo,
    String sufijo = '',
    String textoDefecto = '',
    bool enNuevaLinea = false,
  }) {
    final text = _contenidoCtrl.text;
    final selection = _contenidoCtrl.selection;

    int start = selection.start >= 0 ? selection.start : text.length;
    int end = selection.end >= 0 ? selection.end : text.length;
    if (start > end) {
      final tmp = start;
      start = end;
      end = tmp;
    }

    String prefijoFinal = prefijo;
    String sufijoFinal = sufijo;

    // Si requiere estar en nueva línea y no estamos al inicio ni tras un salto de línea
    if (enNuevaLinea && start > 0 && !text.substring(0, start).endsWith('\n')) {
      prefijoFinal = '\n$prefijo';
    }

    final selectedText = text.substring(start, end);
    final contentToWrap = selectedText.isNotEmpty ? selectedText : textoDefecto;
    final replacement = '$prefijoFinal$contentToWrap$sufijoFinal';

    final newText = text.replaceRange(start, end, replacement);
    final newCursorStart = start + prefijoFinal.length;
    final newCursorEnd = newCursorStart + contentToWrap.length;

    setState(() {
      _contenidoCtrl.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: newCursorStart,
          extentOffset: newCursorEnd,
        ),
      );
    });
  }

  Widget _buildBotonHerramienta({
    required String tooltip,
    required VoidCallback onTap,
    Widget? icon,
    String? label,
    Color? color,
  }) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
          ),
          child: label != null
              ? Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: color ?? theme.colorScheme.onSurface,
                  ),
                )
              : icon,
        ),
      ),
    );
  }

  Widget _buildSeparadorToolbar() {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: Colors.grey.withValues(alpha: 0.3),
    );
  }

  Widget _buildBarraHerramientas(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            // Encabezados
            _buildBotonHerramienta(
              tooltip: 'Encabezado principal (H1)',
              label: 'H1',
              onTap: () => _insertarFormato(prefijo: '# ', textoDefecto: 'Título principal', enNuevaLinea: true),
            ),
            _buildBotonHerramienta(
              tooltip: 'Subtítulo (H2)',
              label: 'H2',
              onTap: () => _insertarFormato(prefijo: '## ', textoDefecto: 'Subtítulo', enNuevaLinea: true),
            ),
            _buildBotonHerramienta(
              tooltip: 'Sección (H3)',
              label: 'H3',
              onTap: () => _insertarFormato(prefijo: '### ', textoDefecto: 'Sección', enNuevaLinea: true),
            ),

            _buildSeparadorToolbar(),

            // Formato de texto
            _buildBotonHerramienta(
              tooltip: 'Negrita (**texto**)',
              icon: const Icon(Icons.format_bold_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '**', sufijo: '**', textoDefecto: 'texto en negrita'),
            ),
            _buildBotonHerramienta(
              tooltip: 'Cursiva (*texto*)',
              icon: const Icon(Icons.format_italic_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '*', sufijo: '*', textoDefecto: 'texto en cursiva'),
            ),
            _buildBotonHerramienta(
              tooltip: 'Tachado (~~texto~~)',
              icon: const Icon(Icons.format_strikethrough_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '~~', sufijo: '~~', textoDefecto: 'tachado'),
            ),
            _buildBotonHerramienta(
              tooltip: 'Código en línea (`código`)',
              icon: const Icon(Icons.code_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '`', sufijo: '`', textoDefecto: 'código'),
            ),

            _buildSeparadorToolbar(),

            // Listas
            _buildBotonHerramienta(
              tooltip: 'Lista con viñetas (- elemento)',
              icon: const Icon(Icons.format_list_bulleted_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '- ', textoDefecto: 'Elemento', enNuevaLinea: true),
            ),
            _buildBotonHerramienta(
              tooltip: 'Lista numerada (1. elemento)',
              icon: const Icon(Icons.format_list_numbered_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '1. ', textoDefecto: 'Primer paso', enNuevaLinea: true),
            ),
            _buildBotonHerramienta(
              tooltip: 'Lista de verificación / tareas (- [ ] )',
              icon: const Icon(Icons.checklist_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '- [ ] ', textoDefecto: 'Tarea pendiente', enNuevaLinea: true),
            ),

            _buildSeparadorToolbar(),

            // Cita y Callouts pedagógicos
            _buildBotonHerramienta(
              tooltip: 'Cita / Bloque destacado (> texto)',
              icon: const Icon(Icons.format_quote_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '> ', textoDefecto: 'Texto de cita o reflexión', enNuevaLinea: true),
            ),
            _buildBotonHerramienta(
              tooltip: 'Cuadro de Nota pedagógica',
              label: '💡 Nota',
              onTap: () => _insertarFormato(prefijo: '> 💡 **Nota:** ', textoDefecto: 'Punto clave a recordar.', enNuevaLinea: true),
            ),
            _buildBotonHerramienta(
              tooltip: 'Cuadro de Ejemplo didáctico',
              label: '📖 Ejemplo',
              onTap: () => _insertarFormato(prefijo: '> 📖 **Ejemplo:** ', textoDefecto: 'Veamos un caso práctico...', enNuevaLinea: true),
            ),
            _buildBotonHerramienta(
              tooltip: 'Cuadro de Alerta / Importante',
              label: '⚠️ Importante',
              color: Colors.amber.shade800,
              onTap: () => _insertarFormato(prefijo: '> ⚠️ **Importante:** ', textoDefecto: 'Presta especial atención aquí.', enNuevaLinea: true),
            ),

            _buildSeparadorToolbar(),

            // Estructura: Enlaces, Tablas, Separadores, Bloques de código
            _buildBotonHerramienta(
              tooltip: 'Insertar Enlace web',
              icon: const Icon(Icons.link_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '[', sufijo: '](https://ejemplo.com)', textoDefecto: 'Texto del enlace'),
            ),
            _buildBotonHerramienta(
              tooltip: 'Insertar Tabla Markdown',
              icon: const Icon(Icons.table_chart_outlined, size: 18),
              onTap: () => _insertarFormato(
                prefijo: '| Concepto | Descripción |\n| --- | --- |\n| Elemento 1 | Definición breve |\n| Elemento 2 | Definición breve |\n',
                textoDefecto: '',
                enNuevaLinea: true,
              ),
            ),
            _buildBotonHerramienta(
              tooltip: 'Línea divisoria horizontal',
              icon: const Icon(Icons.horizontal_rule_rounded, size: 18),
              onTap: () => _insertarFormato(prefijo: '\n---\n', enNuevaLinea: true),
            ),
            _buildBotonHerramienta(
              tooltip: 'Bloque de código multilínea',
              icon: const Icon(Icons.data_object_rounded, size: 18),
              onTap: () => _insertarFormato(
                prefijo: '```\n',
                sufijo: '\n```',
                textoDefecto: '// Escribe aquí tu código, fórmula o texto preformateado',
                enNuevaLinea: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    const purple = Color(0xFF7C3AED);

    final tieneContenido = _tema?.contenido != null && _tema!.contenido!.trim().isNotEmpty;

    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Tema ${widget.numeroTema}: ${widget.temaTitulo}',
                subtitulo: widget.materiaNombre,
                actions: [
                  if (tieneContenido && !_modoEdicion) ...[
                    IconButton(
                      icon: Icon(Icons.quiz_outlined, color: accentText),
                      tooltip: 'Quiz del tema',
                      onPressed: _mostrarModalQuiz,
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, color: accentText),
                      tooltip: 'Editar contenido',
                      onPressed: () => setState(() {
                        _modoEdicion = true;
                        _vistaPreviaEdicion = false;
                      }),
                    ),
                  ],
                  if (_modoEdicion) ...[
                    IconButton(
                      icon: _guardando
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.accent,
                              ),
                            )
                          : Icon(Icons.save_rounded, color: accentText),
                      tooltip: 'Guardar cambios',
                      onPressed: _guardando ? null : _guardarContenidoManual,
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: p.subtitleColor),
                      tooltip: 'Cancelar edición',
                      onPressed: () => setState(() {
                        _modoEdicion = false;
                        _vistaPreviaEdicion = false;
                        _contenidoCtrl.text = _tema?.contenido ?? '';
                      }),
                    ),
                  ],
                ],
              ),
              Expanded(
                child: _cargando
                    ? Center(child: CircularProgressIndicator(color: p.accent))
                    : _modoEdicion
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Selector de modo: Editor vs Vista Previa
                      Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.all(3),
                            child: Row(
                              children: [
                                InkWell(
                                  onTap: () => setState(() => _vistaPreviaEdicion = false),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: !_vistaPreviaEdicion ? primary : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.edit_note_rounded,
                                          size: 16,
                                          color: !_vistaPreviaEdicion ? Colors.white : theme.colorScheme.onSurface,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Editor',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: !_vistaPreviaEdicion ? Colors.white : theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => setState(() => _vistaPreviaEdicion = true),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: _vistaPreviaEdicion ? primary : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.visibility_outlined,
                                          size: 16,
                                          color: _vistaPreviaEdicion ? Colors.white : theme.colorScheme.onSurface,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Vista Previa',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: _vistaPreviaEdicion ? Colors.white : theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${_contenidoCtrl.text.trim().isEmpty ? 0 : _contenidoCtrl.text.trim().split(RegExp(r'\s+')).length} palabras',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Barra de herramientas (solo visible en modo Editor)
                      if (!_vistaPreviaEdicion) ...[
                        _buildBarraHerramientas(theme),
                        const SizedBox(height: 8),
                      ],

                      // Área de edición o Vista previa
                      Expanded(
                        child: _vistaPreviaEdicion
                            ? Container(
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                                ),
                                child: _contenidoCtrl.text.trim().isEmpty
                                    ? Center(
                                        child: Text(
                                          'No hay contenido para previsualizar.',
                                          style: TextStyle(
                                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      )
                                    : Markdown(
                                        data: _contenidoCtrl.text,
                                        padding: const EdgeInsets.all(16),
                                        selectable: true,
                                        styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                                          h1: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                          h2: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                          h3: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                          p: TextStyle(
                                            fontSize: 13.5,
                                            height: 1.5,
                                            color: theme.colorScheme.onSurface.withValues(alpha: 0.88),
                                          ),
                                          listBullet: TextStyle(
                                            color: primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                              )
                            : TextField(
                                controller: _contenidoCtrl,
                                maxLines: null,
                                expands: true,
                                textAlignVertical: TextAlignVertical.top,
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(fontSize: 13.5, height: 1.45),
                                decoration: InputDecoration(
                                  hintText: 'Escribe el contenido de la lección usando formato Markdown...',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  contentPadding: const EdgeInsets.all(14),
                                ),
                              ),
                      ),
                    ],
                  ),
                )
              : !tieneContenido
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 30),
                        Center(
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)]),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: purple.withValues(alpha: 0.3),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 40),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Contenido no generado aún',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Gemini IA puede redactar la lección completa para tus alumnos: objetivos de aprendizaje, '
                          'explicación didáctica paso a paso, ejemplos contextualizados y preguntas de reflexión.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, height: 1.4, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: purple,
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: _generandoIA ? null : () => _generarContenidoIA(forzar: false),
                            icon: _generandoIA
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.auto_awesome_rounded),
                            label: Text(
                              _generandoIA ? 'Generando lección con Gemini...' : 'Generar Contenido con Gemini IA',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: TextButton.icon(
                            onPressed: () => setState(() => _modoEdicion = true),
                            icon: const Icon(Icons.edit_note_rounded),
                            label: const Text('Redactar contenido manualmente'),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        // Barra de acciones superiores cuando ya tiene contenido
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: theme.scaffoldBackgroundColor,
                            border: Border(bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15))),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: purple.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.auto_awesome_rounded, size: 14, color: purple),
                                    SizedBox(width: 4),
                                    Text('Generado con Gemini IA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: purple)),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: purple,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  minimumSize: Size.zero,
                                ),
                                onPressed: _generandoIA ? null : () => _generarContenidoIA(forzar: true),
                                icon: _generandoIA
                                    ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5))
                                    : const Icon(Icons.refresh_rounded, size: 15),
                                label: const Text('Regenerar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 6),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFF97316),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                onPressed: _mostrarModalQuiz,
                                icon: const Icon(Icons.quiz_rounded, size: 14),
                                label: Text(
                                  _quizPreguntas != null && _quizPreguntas!.isNotEmpty
                                      ? 'Quiz (${_quizPreguntas!.length})'
                                      : 'Crear Quiz IA',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Visualizador Markdown
                        Expanded(
                          child: Markdown(
                            data: _tema!.contenido!,
                            padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
                            selectable: true,
                            styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                              h1: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                              h2: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                              h3: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                              p: TextStyle(
                                fontSize: 13.5,
                                height: 1.5,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.88),
                              ),
                              listBullet: TextStyle(
                                color: primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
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
