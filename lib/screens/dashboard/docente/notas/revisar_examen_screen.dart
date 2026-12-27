// screens/dashboard/docente/notas/revisar_examen_screen.dart

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/calificar_examen_docente_provider.dart';
import 'widgets/tarjeta_pregunta_docente.dart';
import '../widgets/docente_module_ui.dart';

class RevisarExamenScreen extends ConsumerStatefulWidget {
  const RevisarExamenScreen({
    super.key,
    required this.evaluacion,
    this.materiaNombre,
    this.gradoParalelo,
  });

  final Evaluacion evaluacion;
  final String? materiaNombre;
  final String? gradoParalelo;

  @override
  ConsumerState<RevisarExamenScreen> createState() => _RevisarExamenScreenState();
}

class _RevisarExamenScreenState extends ConsumerState<RevisarExamenScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _busquedaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _busquedaCtrl.dispose();
    super.dispose();
  }

  void _irARevision(int? intentoId) {
    if (intentoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este estudiante aún no ha iniciado el examen.')),
      );
      return;
    }
    ref.read(calificarExamenDocenteProvider(widget.evaluacion.id).notifier).seleccionarIntento(intentoId);
    _tabController.animateTo(1);
  }

  Future<void> _dialogoLimpiarTodos() async {
    final notifier = ref.read(calificarExamenDocenteProvider(widget.evaluacion.id).notifier);
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Limpiar todos los envíos'),
          ],
        ),
        content: const Text(
          '¿Estás seguro de que deseas reiniciar todos los intentos de esta evaluación? '
          'Se eliminarán todas las respuestas y calificaciones acumuladas para que los alumnos vuelvan a rendirlo desde cero.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, limpiar todos'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      final ok = await notifier.limpiarTodosLosIntentos();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ok ? 'Se limpiaron todos los intentos exitosamente.' : 'Error al limpiar intentos.')),
        );
        _tabController.animateTo(0);
      }
    }
  }

  Future<void> _dialogoReiniciarIndividual(int intentoId, String alumno) async {
    final notifier = ref.read(calificarExamenDocenteProvider(widget.evaluacion.id).notifier);
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reiniciar intento del estudiante'),
        content: Text(
          '¿Deseas borrar las respuestas de $alumno? '
          'El estudiante podrá rendir el examen nuevamente desde cero.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reiniciar intento'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      final ok = await notifier.reiniciarIntento(intentoId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ok ? 'Intento de $alumno reiniciado.' : 'Error al reiniciar.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(calificarExamenDocenteProvider(widget.evaluacion.id));
    final notifier = ref.read(calificarExamenDocenteProvider(widget.evaluacion.id).notifier);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.evaluacion.nombre,
                subtitulo:
                    '${widget.materiaNombre ?? 'Materia'} · ${widget.gradoParalelo ?? 'Curso'} · Máx: ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts',
                actions: [
                  IconButton(
                    icon: Icon(Icons.refresh_rounded, color: accentText),
                    tooltip: 'Actualizar intentos',
                    onPressed: () => notifier.cargar(),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_sweep_rounded,
                      color: Colors.redAccent,
                    ),
                    tooltip: 'Limpiar todos los envíos',
                    onPressed:
                        state.totalEntregados > 0 ? _dialogoLimpiarTodos : null,
                  ),
                ],
              ),
              DocenteSegmentedTabBar(
                controller: _tabController,
                tabs: [
                  docenteSegmentedTab(
                    icon: Icons.people_alt_rounded,
                    label: 'Estudiantes (${state.intentos.length})',
                  ),
                  docenteSegmentedTab(
                    icon: Icons.rate_review_rounded,
                    label: state.detalle != null
                        ? 'Revisión (${state.detalle!.estudianteNombres.split(' ').first})'
                        : 'Revisión',
                  ),
                ],
              ),
              Expanded(
                child: state.isLoading
                    ? Center(child: CircularProgressIndicator(color: p.accent))
                    : state.error != null && state.intentos.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                        const Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        Text(state.error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => notifier.cargar(),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    // PESTAÑA 1: LISTA DE ESTUDIANTES
                    _buildTabEstudiantes(context, state, notifier, theme, isDark, primary),

                    // PESTAÑA 2: DETALLE Y REVISIÓN
                    _buildTabRevision(context, state, notifier, theme, isDark, primary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── PESTAÑA 1: LISTA DE ESTUDIANTES ──
  Widget _buildTabEstudiantes(
    BuildContext context,
    CalificarExamenDocenteState state,
    CalificarExamenDocenteNotifier notifier,
    ThemeData theme,
    bool isDark,
    Color primary,
  ) {
    final filtrados = state.intentosFiltrados;

    return RefreshIndicator(
      onRefresh: () => notifier.cargar(),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Banner de métricas resumen
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
            ),
            child: Row(
              children: [
                _buildKpiItem('Entregados', '${state.totalEntregados}/${state.totalInscritos}', const Color(0xFF3B82F6)),
                _buildKpiItem('Por calificar', '${state.totalPendientes}', const Color(0xFFF59E0B)),
                _buildKpiItem('Revisados', '${state.totalRevisados}', const Color(0xFF10B981)),
                _buildKpiItem('Promedio', '${state.promedioGeneral} pts', primary),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Buscador
          TextField(
            controller: _busquedaCtrl,
            decoration: InputDecoration(
              hintText: 'Buscar por estudiante o código...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _busquedaCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _busquedaCtrl.clear();
                        notifier.setBusqueda('');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              isDense: true,
            ),
            onChanged: (val) => notifier.setBusqueda(val),
          ),

          const SizedBox(height: 10),

          // Filtros rápidos
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Todos (${state.totalInscritos})', 'todos', state.filtro, notifier),
                const SizedBox(width: 6),
                _buildFilterChip('⏳ Por calificar (${state.totalPendientes})', 'pendientes', state.filtro, notifier,
                    activeColor: const Color(0xFFF59E0B)),
                const SizedBox(width: 6),
                _buildFilterChip('✓ Revisados (${state.totalRevisados})', 'completos', state.filtro, notifier,
                    activeColor: const Color(0xFF10B981)),
                const SizedBox(width: 6),
                _buildFilterChip('Sin iniciar (${state.totalSinIniciar})', 'sin_iniciar', state.filtro, notifier,
                    activeColor: Colors.grey),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Lista de tarjetas de estudiantes
          if (filtrados.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Text('No se encontraron estudiantes con ese criterio.', style: TextStyle(color: Colors.grey)),
            )
          else
            ...filtrados.map((item) {
              final esEntregado = item.estadoIntento == 'entregado';
              final esRevisado = item.calificadoCompleto;

              Color estadoBg;
              Color estadoColor;
              String estadoTexto;

              if (esRevisado) {
                estadoBg = const Color(0xFF10B981).withValues(alpha: 0.12);
                estadoColor = const Color(0xFF10B981);
                estadoTexto = 'Revisado';
              } else if (esEntregado) {
                estadoBg = const Color(0xFFF59E0B).withValues(alpha: 0.12);
                estadoColor = const Color(0xFFF59E0B);
                estadoTexto = 'Por calificar';
              } else {
                estadoBg = Colors.grey.withValues(alpha: 0.12);
                estadoColor = Colors.grey;
                estadoTexto = 'Sin iniciar';
              }

              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: state.intentoSeleccionadoId == item.intentoId && item.intentoId != null
                        ? primary
                        : (isDark ? Colors.white10 : Colors.black12),
                    width: state.intentoSeleccionadoId == item.intentoId && item.intentoId != null ? 1.8 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _irARevision(item.intentoId),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: primary.withValues(alpha: 0.15),
                          child: Text(
                            item.estudianteNombres.isNotEmpty ? item.estudianteNombres[0] : 'E',
                            style: TextStyle(fontWeight: FontWeight.bold, color: primary),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.nombreCompleto,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                              Text(
                                'Código: ${item.estudianteCodigo}${item.entregadoEn != null ? ' · Entregado' : ''}',
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: estadoBg, borderRadius: BorderRadius.circular(6)),
                              child: Text(
                                estadoTexto,
                                style: TextStyle(color: estadoColor, fontSize: 10.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.puntajeObtenido != null
                                  ? '${item.puntajeObtenido!.toStringAsFixed(0)} / ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts'
                                  : '- / ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: item.puntajeObtenido != null ? primary : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  // ── PESTAÑA 2: DETALLE Y REVISIÓN DEL ESTUDIANTE ──
  Widget _buildTabRevision(
    BuildContext context,
    CalificarExamenDocenteState state,
    CalificarExamenDocenteNotifier notifier,
    ThemeData theme,
    bool isDark,
    Color primary,
  ) {
    if (state.cargandoDetalle) {
      return const Center(child: CircularProgressIndicator());
    }

    final detalle = state.detalle;
    if (detalle == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.touch_app_rounded, size: 48, color: primary.withValues(alpha: 0.5)),
              const SizedBox(height: 12),
              const Text(
                'Selecciona un estudiante',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              const Text(
                'Elige un estudiante de la pestaña "Estudiantes" para revisar sus respuestas y calificar sus preguntas de desarrollo.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.list_rounded),
                label: const Text('Ver lista de estudiantes'),
                onPressed: () => _tabController.animateTo(0),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Barra superior de navegación entre alumnos
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02),
            border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                tooltip: 'Estudiante anterior',
                onPressed: state.anteriorIntentoId != null
                    ? () => notifier.seleccionarIntento(state.anteriorIntentoId)
                    : null,
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      detalle.nombreEstudianteCompleto,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Puntaje actual: ${detalle.puntajeObtenido.toStringAsFixed(0)} / ${detalle.evaluacionPuntajeMaximo.toStringAsFixed(0)} pts',
                      style: TextStyle(fontSize: 11.5, color: primary, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                tooltip: 'Siguiente estudiante',
                onPressed: state.siguienteIntentoId != null
                    ? () => notifier.seleccionarIntento(state.siguienteIntentoId)
                    : null,
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.restart_alt_rounded, color: Colors.redAccent, size: 20),
                tooltip: 'Reiniciar intento de este alumno',
                onPressed: () => _dialogoReiniciarIndividual(detalle.id, detalle.nombreEstudianteCompleto),
              ),
            ],
          ),
        ),

        // Lista de preguntas
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 80),
            itemCount: detalle.preguntas.length,
            itemBuilder: (context, idx) {
              final p = detalle.preguntas[idx];
              final local = state.calificacionesLocales[p.respuestaId ?? 0];
              final puntos = local?.puntos ?? p.puntajeObtenido ?? 0;
              final feedback = local?.feedback ?? p.retroalimentacion ?? '';

              return TarjetaPreguntaDocente(
                index: idx,
                pregunta: p,
                localPuntos: puntos,
                localFeedback: feedback,
                onPuntosChanged: (pts) {
                  if (p.respuestaId != null) {
                    notifier.actualizarPuntajeLocal(p.respuestaId!, pts, feedback);
                  }
                },
                onFeedbackChanged: (fb) {
                  if (p.respuestaId != null) {
                    notifier.actualizarPuntajeLocal(p.respuestaId!, puntos, fb);
                  }
                },
                onGuardar: () {
                  if (p.respuestaId != null) {
                    notifier.guardarCalificacionRespuesta(p.respuestaId!);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Puntuación guardada.'), duration: Duration(seconds: 1)),
                    );
                  }
                },
                guardando: state.guardando,
              );
            },
          ),
        ),

        // Barra inferior de guardado masivo
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: state.guardando ? null : () => notifier.guardarTodasSubjetivas(pasarAlSiguiente: false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Guardar notas', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: state.guardando
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Guardar y siguiente', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: state.guardando ? null : () => notifier.guardarTodasSubjetivas(pasarAlSiguiente: true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKpiItem(String label, String valor, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(
            valor,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    String valor,
    String seleccionado,
    CalificarExamenDocenteNotifier notifier, {
    Color? activeColor,
  }) {
    final activo = valor == seleccionado;
    return ChoiceChip(
      label: Text(label),
      selected: activo,
      selectedColor: (activeColor ?? Theme.of(context).colorScheme.primary).withValues(alpha: 0.2),
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
        color: activo ? (activeColor ?? Theme.of(context).colorScheme.primary) : null,
      ),
      onSelected: (_) => notifier.setFiltro(valor),
    );
  }
}

