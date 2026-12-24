// screens/dashboard/docente/tareas/docente_materia_tareas_inicial_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/inicial_evaluacion_docente.dart';
import '../../../../models/notas_docente.dart';
import '../../../../models/temario_inicial_docente.dart';
import '../../../../providers/inicial_evaluacion_provider.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/inicial_evaluacion_service.dart';
import '../../../../services/notas_docente_service.dart';
import 'nueva_tarea_screen.dart';

class DocenteMateriaTareasInicialScreen extends ConsumerStatefulWidget {
  const DocenteMateriaTareasInicialScreen({
    super.key,
    required this.materia,
    required this.trimestres,
    this.soloPracticas = false,
  });

  final MateriaDocenteNotas materia;
  final List<MateriaDocenteNotas> trimestres;
  final bool soloPracticas;

  @override
  ConsumerState<DocenteMateriaTareasInicialScreen> createState() =>
      _DocenteMateriaTareasInicialScreenState();
}

class _DocenteMateriaTareasInicialScreenState
    extends ConsumerState<DocenteMateriaTareasInicialScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late MateriaDocenteNotas _materiaActiva;

  // Estado Tab 0: Prácticas de Inicial
  int? _practicaSeleccionadaId;
  final Map<int, String> _calificacionesPractica = {}; // matriculaId -> key escala
  final Map<int, TextEditingController> _observacionesPractica = {};
  bool _guardandoPracticas = false;

  // Estado Tab 1: Lista de Cotejo
  int _campoCotejoIndex = 0;
  final Map<String, String> _cotejoSeleccionado = {}; // "${matriculaId}_${indicadorId}" -> codigo nivel ('ED','DA','DO','DP')
  bool _guardandoCotejo = false;

  // Estado Tab 2: Informes Cualitativos
  int? _matriculaInformeSeleccionada;
  final _informeTextoCtrl = TextEditingController();
  final _informeObsDocenteCtrl = TextEditingController();
  bool _generandoInformeIA = false;
  bool _guardandoInforme = false;

  @override
  void initState() {
    super.initState();
    _materiaActiva = widget.materia;
    _tabController = TabController(length: widget.soloPracticas ? 1 : 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _informeTextoCtrl.dispose();
    _informeObsDocenteCtrl.dispose();
    for (final ctrl in _observacionesPractica.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  int get _periodoId => _materiaActiva.periodoEvaluacionId ?? 1;
  int get _paraleloId => _materiaActiva.paraleloId;
  int get _gradoMateriaId => _materiaActiva.gradoMateriaId;

  CampoInicial get _campoActual => CampoInicial.campos[_campoCotejoIndex];

  MatrizCotejoParams get _cotejoParams => MatrizCotejoParams(
        paraleloId: _paraleloId,
        periodoId: _periodoId,
        gradoMateriaId: _gradoMateriaId,
      );

  InformesInicialParams get _informesParams => InformesInicialParams(
        paraleloId: _paraleloId,
        periodoId: _periodoId,
      );

  void _refrescarTodo() {
    ref.invalidate(
      evaluacionesProvider((
        asignacionId: _materiaActiva.asignacionId,
        periodoEvaluacionId: _materiaActiva.periodoEvaluacionId,
      )),
    );
    ref.invalidate(matrizCotejoProvider(_cotejoParams));
    ref.invalidate(informesInicialProvider(_informesParams));
  }

  // ── ACCIONES TAB 0: PRÁCTICAS ──────────────────────────────────────────
  Future<void> _guardarCalificacionesPractica(int evaluacionId, List<CalificacionEstudiante> lista) async {
    setState(() => _guardandoPracticas = true);
    try {
      final calificaciones = lista
          .where((est) => _calificacionesPractica[est.matriculaId] != null)
          .map((est) {
        final nivel = _calificacionesPractica[est.matriculaId]!;
        final escala = EscalaCualitativaItem.valores.firstWhere(
          (e) => e.key == nivel,
          orElse: () => EscalaCualitativaItem.valores.first,
        );
        final notaNum = nivel == 'muy_bien'
            ? 100.0
            : (nivel == 'bien' ? 80.0 : (nivel == 'regular' ? 60.0 : 40.0));
        final obsCustom = _observacionesPractica[est.matriculaId]?.text.trim() ?? '';
        final obsFinal = obsCustom.isNotEmpty ? obsCustom : escala.label;

        return RegistroCalificacionItem(
          matriculaId: est.matriculaId,
          puntajeObtenido: notaNum,
          estaAusente: false,
          observacion: obsFinal,
        );
      }).toList();

      await NotasDocenteService.registrarMasivo(
        evaluacionId: evaluacionId,
        registros: calificaciones,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Valoraciones cualitativas guardadas exitosamente'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
      ref.invalidate(
        calificacionesEvaluacionProvider(evaluacionId),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _guardandoPracticas = false);
    }
  }

  // ── ACCIONES TAB 1: LISTAS DE COTEJO ─────────────────────────────────────
  void _abrirModalCrearIndicador() {
    final descCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Text(_campoActual.emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Nuevo Indicador · ${_campoActual.nombre}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: TextField(
          controller: descCtrl,
          maxLines: 3,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Ej: Reconoce y nombra los colores primarios en objetos del entorno...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _campoActual.color,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              if (descCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              try {
                await InicialEvaluacionService.crearIndicador(
                  gradoMateriaId: _gradoMateriaId,
                  descripcion: descCtrl.text.trim(),
                  periodoEvaluacionId: _periodoId,
                );
                ref.invalidate(matrizCotejoProvider(_cotejoParams));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Indicador de logro agregado')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error al crear indicador: $e')),
                  );
                }
              }
            },
            child: const Text('Crear Indicador'),
          ),
        ],
      ),
    );
  }

  Future<void> _guardarCotejo(List<NivelLogro> niveles) async {
    setState(() => _guardandoCotejo = true);
    try {
      final mapaNiveles = {for (final n in niveles) n.codigo: n.id};
      final registros = <Map<String, dynamic>>[];

      _cotejoSeleccionado.forEach((key, codigoNivel) {
        final parts = key.split('_');
        if (parts.length == 2) {
          final matriculaId = int.parse(parts[0]);
          final indicadorId = int.parse(parts[1]);
          final nivelId = mapaNiveles[codigoNivel];

          registros.add({
            'matricula_id': matriculaId,
            'indicador_logro_id': indicadorId,
            'periodo_evaluacion_id': _periodoId,
            'nivel_logro_id': nivelId,
          });
        }
      });

      if (registros.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No hay cambios en la lista de cotejo para guardar')),
        );
        setState(() => _guardandoCotejo = false);
        return;
      }

      await InicialEvaluacionService.guardarCotejoBulk(registros);
      ref.invalidate(matrizCotejoProvider(_cotejoParams));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lista de cotejo guardada (${registros.length} valoraciones)'),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar cotejo: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _guardandoCotejo = false);
    }
  }

  // ── ACCIONES TAB 2: INFORMES CUALITATIVOS ────────────────────────────────
  Future<void> _generarInformeIA(int matriculaId) async {
    setState(() => _generandoInformeIA = true);
    try {
      final res = await InicialEvaluacionService.generarInformeIA(
        matriculaId: matriculaId,
        periodoId: _periodoId,
        observacionesDocente: _informeObsDocenteCtrl.text.trim(),
      );
      setState(() {
        _informeTextoCtrl.text = res.texto;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✨ Gemini redactó el informe cualitativo exitosamente'),
            backgroundColor: Color(0xFF0288D1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al redactar con IA: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generandoInformeIA = false);
    }
  }

  Future<void> _guardarInforme(int matriculaId, {bool publicar = false}) async {
    if (_informeTextoCtrl.text.trim().isEmpty) return;
    setState(() => _guardandoInforme = true);
    try {
      await InicialEvaluacionService.guardarInforme(
        matriculaId: matriculaId,
        periodoId: _periodoId,
        texto: _informeTextoCtrl.text.trim(),
        observacionesDocente: _informeObsDocenteCtrl.text.trim(),
        estado: publicar ? 'publicado' : 'borrador',
      );

      if (publicar) {
        await InicialEvaluacionService.publicarInforme(
          matriculaId: matriculaId,
          periodoId: _periodoId,
        );
      }

      ref.invalidate(informesInicialProvider(_informesParams));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(publicar ? 'Informe publicado oficialmente' : 'Borrador guardado'),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar informe: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _guardandoInforme = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final esModoTareas = widget.soloPracticas;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          esModoTareas
              ? '${widget.materia.materiaNombre} · Prácticas'
              : '${widget.materia.materiaNombre} · Calificaciones',
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 1. BANNER INSTITUCIONAL CABECERA
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: _HeaderBannerInicialTareas(
              materia: _materiaActiva,
              trimestres: widget.trimestres,
              onTrimestreCambiado: (nuevo) {
                setState(() => _materiaActiva = nuevo);
                _refrescarTodo();
              },
            ),
          ),

          if (!esModoTareas) ...[
            // 2. TABS DINÁMICOS DE EVALUACIÓN CUALITATIVA (LISTA COTEJO / INFORMES IA)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFFFACC15), Color(0xFFD97706)]
                      : const [Color(0xFF0288D1), Color(0xFF01579B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: (isDark ? Colors.black : Colors.white).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                labelColor: isDark ? const Color(0xFF141414) : Colors.white,
                unselectedLabelColor: isDark ? const Color(0xFF141414).withValues(alpha: 0.65) : Colors.white70,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                tabs: const [
                  Tab(
                    icon: Icon(Icons.task_alt_rounded, size: 20),
                    text: 'Prácticas',
                  ),
                  Tab(
                    icon: Icon(Icons.edit_note_rounded, size: 20),
                    text: 'Lista Cotejo',
                  ),
                  Tab(
                    icon: Icon(Icons.psychology_rounded, size: 19),
                    text: 'Informes (IA)',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 3. CONTENIDO
          Expanded(
            child: esModoTareas
                ? _TabPracticasInicial(
                    materia: _materiaActiva,
                    practicaSeleccionadaId: _practicaSeleccionadaId,
                    onSeleccionarPractica: (id) => setState(() => _practicaSeleccionadaId = id),
                    calificaciones: _calificacionesPractica,
                    observaciones: _observacionesPractica,
                    guardando: _guardandoPracticas,
                    onGuardar: _guardarCalificacionesPractica,
                    onNuevaPractica: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NuevaTareaScreen(
                            materia: _materiaActiva,
                          ),
                        ),
                      ).then((_) => _refrescarTodo());
                    },
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      // TAB 0: Calificar Prácticas Lúdicas (Muy Bien, Bien, Regular, Apoyo)
                      _TabPracticasInicial(
                        materia: _materiaActiva,
                        practicaSeleccionadaId: _practicaSeleccionadaId,
                        onSeleccionarPractica: (id) => setState(() => _practicaSeleccionadaId = id),
                        calificaciones: _calificacionesPractica,
                        observaciones: _observacionesPractica,
                        guardando: _guardandoPracticas,
                        onGuardar: _guardarCalificacionesPractica,
                        onNuevaPractica: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NuevaTareaScreen(
                                materia: _materiaActiva,
                              ),
                            ),
                          ).then((_) => _refrescarTodo());
                        },
                      ),
                      // TAB 1: Lista de Cotejo por Campos
                      _TabListaCotejoInicial(
                        params: _cotejoParams,
                        campoSeleccionadoIndex: _campoCotejoIndex,
                        onSeleccionarCampo: (idx) => setState(() => _campoCotejoIndex = idx),
                        onNuevoIndicador: _abrirModalCrearIndicador,
                        cotejoSeleccionado: _cotejoSeleccionado,
                        onMarcarCotejo: (matriculaId, indicadorId, codigoNivel) {
                          setState(() {
                            _cotejoSeleccionado['${matriculaId}_$indicadorId'] = codigoNivel;
                          });
                        },
                        guardando: _guardandoCotejo,
                        onGuardar: _guardarCotejo,
                      ),

                      // TAB 1: Informes Descriptivos con Gemini IA
                      _TabInformesInicial(
                        params: _informesParams,
                        matriculaSeleccionada: _matriculaInformeSeleccionada,
                        onSeleccionarMatricula: (mId, textoExistente, obsExistente) {
                          setState(() {
                            _matriculaInformeSeleccionada = mId;
                            _informeTextoCtrl.text = textoExistente ?? '';
                            _informeObsDocenteCtrl.text = obsExistente ?? '';
                          });
                        },
                        textoCtrl: _informeTextoCtrl,
                        obsDocenteCtrl: _informeObsDocenteCtrl,
                        generandoIA: _generandoInformeIA,
                        guardando: _guardandoInforme,
                        onGenerarIA: () {
                          if (_matriculaInformeSeleccionada != null) {
                            _generarInformeIA(_matriculaInformeSeleccionada!);
                          }
                        },
                        onGuardar: (publicar) {
                          if (_matriculaInformeSeleccionada != null) {
                            _guardarInforme(_matriculaInformeSeleccionada!, publicar: publicar);
                          }
                        },
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ── BANNER INSTITUCIONAL DE TAREAS INICIAL ────────────────────────────────
class _HeaderBannerInicialTareas extends StatelessWidget {
  const _HeaderBannerInicialTareas({
    required this.materia,
    required this.trimestres,
    required this.onTrimestreCambiado,
  });

  final MateriaDocenteNotas materia;
  final List<MateriaDocenteNotas> trimestres;
  final ValueChanged<MateriaDocenteNotas> onTrimestreCambiado;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final textColor = isDark ? const Color(0xFF141414) : Colors.white;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFFFACC15), Color(0xFFD97706)]
              : const [Color(0xFF0288D1), Color(0xFF01579B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.black : Colors.white).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.child_care_rounded, size: 13, color: textColor),
                    const SizedBox(width: 4),
                    Text(
                      'NIVEL INICIAL · CUALITATIVO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Selector de Trimestre
              if (trimestres.length > 1)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: materia.periodoEvaluacionId,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF0288D1),
                      icon: Icon(Icons.arrow_drop_down, color: textColor, size: 20),
                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12),
                      items: trimestres.map((t) {
                        return DropdownMenuItem<int>(
                          value: t.periodoEvaluacionId,
                          child: Text(t.trimestreNombre ?? t.periodoNombre),
                        );
                      }).toList(),
                      onChanged: (val) {
                        final found = trimestres.firstWhere((t) => t.periodoEvaluacionId == val);
                        onTrimestreCambiado(found);
                      },
                    ),
                  ),
                )
              else
                Text(
                  materia.trimestreNombre ?? '1° Trimestre',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            materia.materiaNombre,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${materia.gradoNombre} "${materia.paraleloNombre}" · ${materia.totalEstudiantes} niños/as',
            style: TextStyle(fontSize: 12, color: textColor.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }
}

// ── TAB 0: PRÁCTICAS Y TAREAS LÚDICAS DE INICIAL ──────────────────────────
class _TabPracticasInicial extends ConsumerWidget {
  const _TabPracticasInicial({
    required this.materia,
    required this.practicaSeleccionadaId,
    required this.onSeleccionarPractica,
    required this.calificaciones,
    required this.observaciones,
    required this.guardando,
    required this.onGuardar,
    required this.onNuevaPractica,
  });

  final MateriaDocenteNotas materia;
  final int? practicaSeleccionadaId;
  final ValueChanged<int> onSeleccionarPractica;
  final Map<int, String> calificaciones;
  final Map<int, TextEditingController> observaciones;
  final bool guardando;
  final Function(int, List<CalificacionEstudiante>) onGuardar;
  final VoidCallback onNuevaPractica;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final evsAsync = ref.watch(
      evaluacionesProvider((
        asignacionId: materia.asignacionId,
        periodoEvaluacionId: materia.periodoEvaluacionId,
      )),
    );

    return evsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar prácticas: $e')),
      data: (evaluaciones) {
        if (evaluaciones.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.assignment_add, color: isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1), size: 34),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No hay prácticas creadas aún',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Crea una práctica lúdica para los niños y califícala con la escala cualitativa.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onNuevaPractica,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Nueva Práctica'),
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final idActiva = practicaSeleccionadaId ?? evaluaciones.first.id;
        final evActiva = evaluaciones.firstWhere((e) => e.id == idActiva, orElse: () => evaluaciones.first);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            // Botón Crear y Selector horizontal de prácticas
            Row(
              children: [
                FilledButton.icon(
                  onPressed: onNuevaPractica,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Crear', style: TextStyle(fontSize: 12)),
                  style: FilledButton.styleFrom(
                    backgroundColor: isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: evaluaciones.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, i) {
                        final ev = evaluaciones[i];
                        final sel = ev.id == idActiva;
                        return ChoiceChip(
                          label: Text(ev.nombre, style: TextStyle(fontSize: 11.5, fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                          selected: sel,
                          selectedColor: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: isDark ? 0.3 : 0.15),
                          side: BorderSide(
                            color: sel ? (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)) : theme.dividerColor.withValues(alpha: 0.2),
                          ),
                          onSelected: (_) => onSeleccionarPractica(ev.id),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Tarjeta de la Práctica Activa
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Actividad Lúdica',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)),
                        ),
                      ),
                      const Spacer(),
                      if (evActiva.fechaLimite != null)
                        Text(
                          'Límite: ${evActiva.fechaLimite!.split("T").first}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    evActiva.nombre,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  if (evActiva.descripcion != null && evActiva.descripcion!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      evActiva.descripcion!,
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Planilla de Estudiantes con Escala Cualitativa
            Consumer(
              builder: (context, ref, _) {
                final califsAsync = ref.watch(calificacionesEvaluacionProvider(idActiva));
                return califsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error al cargar alumnos: $e'),
                  data: (estudiantes) {
                    // Inicializar valoraciones si vienen del backend
                    for (final est in estudiantes) {
                      if (!calificaciones.containsKey(est.matriculaId)) {
                        final obs = (est.observacion ?? '').toLowerCase();
                        if (obs.contains('muy bien') || obs.contains('pleno') || obs.contains('sobresaliente')) {
                          calificaciones[est.matriculaId] = 'muy_bien';
                        } else if (obs.contains('bien') || obs.contains('óptimo') || obs.contains('optimo')) {
                          calificaciones[est.matriculaId] = 'bien';
                        } else if (obs.contains('regular') || obs.contains('proceso') || obs.contains('aceptable')) {
                          calificaciones[est.matriculaId] = 'regular';
                        } else if (obs.contains('apoyo') || obs.contains('desarrollo')) {
                          calificaciones[est.matriculaId] = 'apoyo';
                        } else if (est.puntajeObtenido != null && est.puntajeObtenido! > 0) {
                          final p = est.puntajeObtenido!;
                          final key = p >= 90
                              ? 'muy_bien'
                              : (p >= 75 ? 'bien' : (p >= 55 ? 'regular' : 'apoyo'));
                          calificaciones[est.matriculaId] = key;
                        }
                      }
                      if (!observaciones.containsKey(est.matriculaId)) {
                        observaciones[est.matriculaId] = TextEditingController(text: est.observacion ?? '');
                      }
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Valoración de los Niños (${estudiantes.length})',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                            ),
                            FilledButton.icon(
                              onPressed: guardando ? null : () => onGuardar(idActiva, estudiantes),
                              icon: guardando
                                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.save_rounded, size: 15),
                              label: Text(guardando ? 'Guardando...' : 'Guardar Notas', style: const TextStyle(fontSize: 12)),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        ...estudiantes.map((est) {
                          final valoracionActual = calificaciones[est.matriculaId];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.15),
                                        child: Text(est.iniciales, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          est.nombreCompleto,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // 4 Botones Cualitativos
                                  Row(
                                    children: EscalaCualitativaItem.valores.map((item) {
                                      final sel = valoracionActual == item.key;
                                      return Expanded(
                                        child: GestureDetector(
                                          onTap: () {
                                            calificaciones[est.matriculaId] = item.key;
                                            (context as Element).markNeedsBuild();
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 150),
                                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                            decoration: BoxDecoration(
                                              color: sel
                                                  ? item.color.withValues(alpha: 0.2)
                                                  : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: sel ? item.color : Colors.transparent,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: Column(
                                              children: [
                                                Text(item.emoji, style: const TextStyle(fontSize: 14)),
                                                const SizedBox(height: 2),
                                                Text(
                                                  item.label,
                                                  style: TextStyle(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: sel ? item.color : Colors.grey,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }
}

// ── TAB 1: LISTAS DE COTEJO POR CAMPOS ────────────────────────────────────
class _TabListaCotejoInicial extends ConsumerWidget {
  const _TabListaCotejoInicial({
    required this.params,
    required this.campoSeleccionadoIndex,
    required this.onSeleccionarCampo,
    required this.onNuevoIndicador,
    required this.cotejoSeleccionado,
    required this.onMarcarCotejo,
    required this.guardando,
    required this.onGuardar,
  });

  final MatrizCotejoParams params;
  final int campoSeleccionadoIndex;
  final ValueChanged<int> onSeleccionarCampo;
  final VoidCallback onNuevoIndicador;
  final Map<String, String> cotejoSeleccionado;
  final Function(int, int, String) onMarcarCotejo;
  final bool guardando;
  final Function(List<NivelLogro>) onGuardar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final nivelesAsync = ref.watch(nivelesLogroProvider);
    final cotejoAsync = ref.watch(matrizCotejoProvider(params));

    final campoActual = CampoInicial.campos[campoSeleccionadoIndex];

    return cotejoAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar listas de cotejo: $e')),
      data: (matriz) {
        final indicadoresCampo = matriz.indicadores.where(
          (i) => i.campoCodigo == campoActual.codigo || (i.campoCodigo == null),
        ).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            // Selector horizontal de los 4 Campos
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: CampoInicial.campos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final c = CampoInicial.campos[idx];
                  final sel = idx == campoSeleccionadoIndex;
                  return ChoiceChip(
                    avatar: Text(c.emoji, style: const TextStyle(fontSize: 14)),
                    label: Text(c.nombre, style: TextStyle(fontSize: 11.5, fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                    selected: sel,
                    selectedColor: c.color.withValues(alpha: isDark ? 0.3 : 0.15),
                    side: BorderSide(color: sel ? c.color : theme.dividerColor.withValues(alpha: 0.2)),
                    onSelected: (_) => onSeleccionarCampo(idx),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            // Cabecera del Campo y Acciones
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        campoActual.nombre,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: campoActual.color),
                      ),
                      Text(
                        '${indicadoresCampo.length} indicadores · ${matriz.estudiantes.length} niños/as',
                        style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: onNuevoIndicador,
                  icon: const Icon(Icons.add_circle_outline, size: 15),
                  label: const Text('Indicador', style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: campoActual.color,
                    side: BorderSide(color: campoActual.color),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const SizedBox(width: 6),
                nivelesAsync.when(
                  data: (niveles) => FilledButton(
                    onPressed: guardando ? null : () => onGuardar(niveles),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(guardando ? 'Guardando...' : 'Guardar', style: const TextStyle(fontSize: 11)),
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Matriz de Indicadores y Niños
            if (indicadoresCampo.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
                ),
                child: Column(
                  children: [
                    Text(campoActual.emoji, style: const TextStyle(fontSize: 32)),
                    const SizedBox(height: 8),
                    const Text('No hay indicadores registrados para este campo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    const Text('Pulsa "+ Indicador" para agregar un criterio de desarrollo.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              )
            else
              ...indicadoresCampo.map((ind) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '📌 ${ind.descripcion}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 8),

                        ...matriz.estudiantes.map((est) {
                          final key = '${est.matriculaId}_${ind.id}';
                          // Buscar si ya tiene registro guardado en matriz
                          final reg = matriz.registros.cast<RegistroCotejo?>().firstWhere(
                                (r) => r?.matriculaId == est.matriculaId && r?.indicadorLogroId == ind.id,
                                orElse: () => null,
                              );
                          final actual = cotejoSeleccionado[key] ?? reg?.nivelCodigo;

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    est.nombreCompleto,
                                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                // Badges ED, DA, DO, DP
                                Expanded(
                                  flex: 4,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      _NivelCotejoBadge(
                                        codigo: 'ED',
                                        color: const Color(0xFFEF4444),
                                        seleccionado: actual == 'ED',
                                        onTap: () => onMarcarCotejo(est.matriculaId, ind.id, 'ED'),
                                      ),
                                      _NivelCotejoBadge(
                                        codigo: 'DA',
                                        color: const Color(0xFFF59E0B),
                                        seleccionado: actual == 'DA',
                                        onTap: () => onMarcarCotejo(est.matriculaId, ind.id, 'DA'),
                                      ),
                                      _NivelCotejoBadge(
                                        codigo: 'DO',
                                        color: const Color(0xFF0288D1),
                                        seleccionado: actual == 'DO',
                                        onTap: () => onMarcarCotejo(est.matriculaId, ind.id, 'DO'),
                                      ),
                                      _NivelCotejoBadge(
                                        codigo: 'DP',
                                        color: const Color(0xFF16A34A),
                                        seleccionado: actual == 'DP',
                                        onTap: () => onMarcarCotejo(est.matriculaId, ind.id, 'DP'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _NivelCotejoBadge extends StatelessWidget {
  const _NivelCotejoBadge({
    required this.codigo,
    required this.color,
    required this.seleccionado,
    required this.onTap,
  });

  final String codigo;
  final Color color;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: seleccionado ? color : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: seleccionado ? color : color.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          codigo,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: seleccionado ? Colors.white : color,
          ),
        ),
      ),
    );
  }
}

// ── TAB 2: INFORMES CUALITATIVOS CON IA (GEMINI) ───────────────────────────
class _TabInformesInicial extends ConsumerWidget {
  const _TabInformesInicial({
    required this.params,
    required this.matriculaSeleccionada,
    required this.onSeleccionarMatricula,
    required this.textoCtrl,
    required this.obsDocenteCtrl,
    required this.generandoIA,
    required this.guardando,
    required this.onGenerarIA,
    required this.onGuardar,
  });

  final InformesInicialParams params;
  final int? matriculaSeleccionada;
  final Function(int, String?, String?) onSeleccionarMatricula;
  final TextEditingController textoCtrl;
  final TextEditingController obsDocenteCtrl;
  final bool generandoIA;
  final bool guardando;
  final VoidCallback onGenerarIA;
  final Function(bool) onGuardar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final informesAsync = ref.watch(informesInicialProvider(params));

    return informesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar informes: $e')),
      data: (informes) {
        if (informes.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'No hay estudiantes registrados para generar informes cualitativos.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
          );
        }

        final mIdActiva = matriculaSeleccionada ?? informes.first.matriculaId;
        final infActivo = informes.firstWhere(
          (i) => i.matriculaId == mIdActiva,
          orElse: () => informes.first,
        );

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            // Selector horizontal de niños/as
            const Text(
              'Selecciona al estudiante:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: informes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final inf = informes[i];
                  final sel = inf.matriculaId == mIdActiva;
                  final publicado = inf.estado == 'publicado';

                  return ChoiceChip(
                    avatar: Icon(
                      publicado ? Icons.check_circle_rounded : Icons.edit_note_rounded,
                      size: 15,
                      color: publicado ? Colors.green : Colors.amber,
                    ),
                    label: Text(
                      inf.nombreEstudiante,
                      style: TextStyle(fontSize: 11.5, fontWeight: sel ? FontWeight.bold : FontWeight.normal),
                    ),
                    selected: sel,
                    selectedColor: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: isDark ? 0.3 : 0.15),
                    side: BorderSide(
                      color: sel ? (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)) : theme.dividerColor.withValues(alpha: 0.2),
                    ),
                    onSelected: (_) {
                      onSeleccionarMatricula(inf.matriculaId, inf.texto, inf.observacionesDocente);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Editor del Informe Cualitativo
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              infActivo.nombreEstudiante,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            Text(
                              infActivo.estado == 'publicado' ? '✅ Informe Oficial Publicado' : '📝 En Borrador',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: infActivo.estado == 'publicado' ? Colors.green : Colors.amber.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Botón Generar con IA
                      FilledButton.icon(
                        onPressed: generandoIA ? null : onGenerarIA,
                        icon: generandoIA
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.auto_awesome_rounded, size: 16),
                        label: Text(generandoIA ? 'Redactando...' : 'Gemini IA', style: const TextStyle(fontSize: 11.5)),
                        style: FilledButton.styleFrom(
                          backgroundColor: isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Observaciones del docente para alimentar la IA
                  TextField(
                    controller: obsDocenteCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Notas / Observaciones del docente (opcional para la IA)',
                      hintText: 'Ej: Muy participativo en canciones, le cuesta compartir juguetes...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Texto del informe cualitativo
                  TextField(
                    controller: textoCtrl,
                    maxLines: 6,
                    decoration: InputDecoration(
                      labelText: 'Redacción del Informe Descriptivo y Cualitativo *',
                      hintText: 'El texto descriptivo de los logros del estudiante...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Acciones Guardar Borrador / Publicar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: guardando ? null : () => onGuardar(false),
                        child: const Text('Guardar Borrador', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: guardando ? null : () => onGuardar(true),
                        icon: const Icon(Icons.verified_rounded, size: 16),
                        label: const Text('Publicar Oficial', style: TextStyle(fontSize: 12)),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
