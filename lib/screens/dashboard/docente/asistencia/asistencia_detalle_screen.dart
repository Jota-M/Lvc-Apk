// screens/dashboard/docente/asistencia/asistencia_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/asistencia_docente.dart';
import '../../../../providers/asistencia_docente_provider.dart';
import '../../../../services/asistencia_docente_service.dart';
import '../widgets/docente_module_ui.dart';
import 'asistencia_semanal_tab.dart';

const _estadosConfig = [
  (EstadoAsistencia.presente, Color(0xFF10B981)),
  (EstadoAsistencia.ausente, Color(0xFFEF4444)),
  (EstadoAsistencia.tardanza, Color(0xFFF59E0B)),
  (EstadoAsistencia.justificado, Color(0xFF3B82F6)),
  (EstadoAsistencia.faltaParcial, Color(0xFF8B5CF6)),
];

Color _colorEstado(EstadoAsistencia? e) {
  if (e == null) return Colors.grey;
  return _estadosConfig.firstWhere((c) => c.$1 == e).$2;
}

class AsistenciaDetalleScreen extends ConsumerStatefulWidget {
  const AsistenciaDetalleScreen({
    super.key,
    required this.asignacion,
    required this.fecha,
  });
  final AsignacionDocente asignacion;
  final String fecha;

  @override
  ConsumerState<AsistenciaDetalleScreen> createState() =>
      _AsistenciaDetalleScreenState();
}

class _AsistenciaDetalleScreenState
    extends ConsumerState<AsistenciaDetalleScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 4,
    vsync: this,
  );
  late String _fechaActual = widget.fecha;

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _irAPaseDia(String nuevaFecha) {
    setState(() => _fechaActual = nuevaFecha);
    _tabController.animateTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.asignacion.materiaNombre,
                subtitulo:
                    '${widget.asignacion.gradoNombre} "${widget.asignacion.paraleloNombre}" · $_fechaActual',
                trailingIcon: Icons.fact_check_rounded,
              ),
              DocenteSegmentedTabBar(
                controller: _tabController,
                isScrollable: true,
                tabs: [
                  docenteSegmentedTab(label: 'Pase de Lista'),
                  docenteSegmentedTab(label: 'Semanal'),
                  docenteSegmentedTab(label: 'Resumen'),
                  docenteSegmentedTab(label: 'Permisos'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _PaseListaTab(
                      asignacion: widget.asignacion,
                      fecha: _fechaActual,
                      onGuardado: () => _tabController.animateTo(2),
                    ),
                    AsistenciaSemanalTab(
                      asignacionId: widget.asignacion.asignacionId,
                      fechaInicial: _fechaActual,
                      fechaActualPase: _fechaActual,
                      onIrAPaseDia: _irAPaseDia,
                    ),
                    _ResumenTab(asignacionId: widget.asignacion.asignacionId),
                    _PermisosTab(
                      asignacionId: widget.asignacion.asignacionId,
                      fecha: _fechaActual,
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

// ═══════════════════════════════════ PASE DE LISTA ═══════════════════════

class _PaseListaTab extends ConsumerStatefulWidget {
  const _PaseListaTab({
    required this.asignacion,
    required this.fecha,
    required this.onGuardado,
  });
  final AsignacionDocente asignacion;
  final String fecha;
  final VoidCallback onGuardado;

  @override
  ConsumerState<_PaseListaTab> createState() => _PaseListaTabState();
}

class _PaseListaTabState extends ConsumerState<_PaseListaTab> {
  final _busquedaCtrl = TextEditingController();
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(listaDiaProvider.notifier)
          .cargar(widget.asignacion.asignacionId, widget.fecha),
    );
  }

  @override
  void didUpdateWidget(covariant _PaseListaTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fecha != widget.fecha ||
        oldWidget.asignacion.asignacionId != widget.asignacion.asignacionId) {
      Future.microtask(
        () => ref
            .read(listaDiaProvider.notifier)
            .cargar(widget.asignacion.asignacionId, widget.fecha),
      );
    }
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(listaDiaProvider);
    final notifier = ref.read(listaDiaProvider.notifier);

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && state.lista.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(state.error!),
        ),
      );
    }
    if (state.lista.isEmpty) {
      return const Center(child: Text('Sin estudiantes en esta materia'));
    }

    final listaFiltrada = _busqueda.trim().isEmpty
        ? state.lista
        : state.lista
              .where(
                (e) =>
                    '${e.estudianteNombres} ${e.estudianteApellidos} ${e.estudianteCodigo}'
                        .toLowerCase()
                        .contains(_busqueda.toLowerCase()),
              )
              .toList();

    final completo = state.porcentajeCompletado == 100;
    final noProgramada = state.sinClaseProgramada;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (noProgramada) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFD97706),
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Sin clase programada según el horario oficial',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: Color(0xFFD97706),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (state.mensajeHorario != null &&
                          state.mensajeHorario!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          state.mensajeHorario!,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                      if (state.diasPermitidos.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Días con clase: ${state.diasPermitidos.join(', ')}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else if (state.tieneClaseProgramada == true &&
                  state.horariosDia != null &&
                  state.horariosDia!.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Clase: ${state.horariosDia!}'
                          '${state.aulaDia != null && state.aulaDia!.isNotEmpty ? ' · Aula ${state.aulaDia!}' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Progreso
              DocenteSurfaceCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Progreso del pase',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '${state.marcados} / ${state.lista.length} (${state.porcentajeCompletado}%)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: completo
                                ? const Color(0xFF10B981)
                                : theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: state.porcentajeCompletado / 100,
                        minHeight: 7,
                        backgroundColor: theme.dividerColor.withValues(
                          alpha: 0.15,
                        ),
                        valueColor: AlwaysStoppedAnimation(
                          completo
                              ? const Color(0xFF10B981)
                              : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Buscador
              DocenteSearchField(
                controller: _busquedaCtrl,
                hintText: 'Buscar estudiante...',
                onChanged: (v) => setState(() => _busqueda = v),
                onClear: () => setState(() => _busqueda = ''),
              ),
              const SizedBox(height: 10),
              // Marcar todos
              Row(
                children: [
                  const Text(
                    'Todos:',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ..._estadosConfig
                      .take(3)
                      .map(
                        (cfg) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Opacity(
                            opacity: noProgramada ? 0.4 : 1,
                            child: _ChipEstadoAccion(
                              label: cfg.$1.labelCorto,
                              color: cfg.$2,
                              onTap: noProgramada
                                  ? null
                                  : () => notifier.marcarTodos(cfg.$1),
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: listaFiltrada.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final est = listaFiltrada[i];
              final marcacion = state.marcaciones[est.matriculaId];
              return _FilaEstudiante(
                numero: i + 1,
                est: est,
                estadoActual: marcacion?.estado,
                disabled: noProgramada,
                onMarcar: (estado) =>
                    notifier.marcar(est.matriculaId, estado: estado),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.15),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${state.marcados} de ${state.lista.length} marcados',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: state.isSaving || state.marcados == 0 || noProgramada
                    ? null
                    : () async {
                        final ok = await notifier.guardar(
                          widget.asignacion.asignacionId,
                          widget.fecha,
                        );
                        if (ok && context.mounted) {
                          ref.invalidate(
                            reporteClaseProvider(widget.asignacion.asignacionId),
                          );
                          ref.invalidate(asistenciaSemanalProvider);
                          ref.invalidate(
                            misAsignacionesProvider(widget.fecha),
                          );
                          notifier.cargar(
                            widget.asignacion.asignacionId,
                            widget.fecha,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Lista guardada correctamente'),
                            ),
                          );
                          widget.onGuardado();
                        } else if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ref.read(listaDiaProvider).error ??
                                    'Error al guardar',
                              ),
                            ),
                          );
                        }
                      },
                icon: state.isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(
                  state.isSaving
                      ? 'Guardando...'
                      : noProgramada
                          ? 'Día sin clase'
                          : 'Guardar (${state.marcados})',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChipEstadoAccion extends StatelessWidget {
  const _ChipEstadoAccion({
    required this.label,
    required this.color,
    required this.onTap,
  });
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _FilaEstudiante extends StatelessWidget {
  const _FilaEstudiante({
    required this.numero,
    required this.est,
    required this.estadoActual,
    required this.onMarcar,
    this.disabled = false,
  });
  final int numero;
  final EstudianteDia est;
  final EstadoAsistencia? estadoActual;
  final void Function(EstadoAsistencia?) onMarcar;
  final bool disabled;

  String _etiquetaPermiso() {
    final motivoTexto = est.permisoMotivo != null
        ? (motivosPermiso[est.permisoMotivo] ?? est.permisoMotivo!)
        : null;
    final horario = est.permisoEsDiaCompleto
        ? 'Día completo'
        : (est.permisoHoraInicio != null && est.permisoHoraFin != null
            ? '${est.permisoHoraInicio}–${est.permisoHoraFin}'
            : null);
    final partes = <String>[
      'Con permiso',
      ?motivoTexto,
      ?horario,
      if (est.permisoCodigo != null && est.permisoCodigo!.isNotEmpty)
        est.permisoCodigo!,
    ];
    return partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorEstado(estadoActual);
    final tienePermiso =
        est.tienePermisoAprobado || est.solicitudPermisoId != null;
    const azulPermiso = Color(0xFF2563EB);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: estadoActual != null
              ? color.withValues(alpha: 0.35)
              : theme.dividerColor.withValues(alpha: 0.18),
        ),
        color: estadoActual != null ? color.withValues(alpha: 0.06) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 20,
                child: Text(
                  '$numero',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                radius: 16,
                backgroundColor: estadoActual != null
                    ? color.withValues(alpha: 0.7)
                    : Colors.grey.withValues(alpha: 0.5),
                child: Text(
                  est.iniciales,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      est.nombreCompleto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: estadoActual != null ? color : null,
                      ),
                    ),
                    Text(
                      est.estudianteCodigo,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Colors.grey,
                      ),
                    ),
                    if (tienePermiso) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: azulPermiso.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: azulPermiso.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified_outlined,
                              size: 13,
                              color: azulPermiso,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _etiquetaPermiso(),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: azulPermiso,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: _estadosConfig.map((cfg) {
              final selected = estadoActual == cfg.$1;
              return Padding(
                padding: const EdgeInsets.only(left: 5),
                child: Opacity(
                  opacity: disabled ? 0.38 : 1,
                  child: InkWell(
                    onTap: disabled
                        ? null
                        : () => onMarcar(selected ? null : cfg.$1),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: selected
                            ? cfg.$2.withValues(alpha: 0.15)
                            : theme.dividerColor.withValues(alpha: 0.06),
                        border: Border.all(
                          color: selected ? cfg.$2 : Colors.transparent,
                          width: 1.4,
                        ),
                      ),
                      child: Text(
                        cfg.$1.labelCorto,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: selected ? cfg.$2 : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════ RESUMEN ═════════════════════════

Color _colorPct(double p) => p >= 80
    ? const Color(0xFF10B981)
    : p >= 65
    ? const Color(0xFFF59E0B)
    : const Color(0xFFEF4444);

class _ResumenTab extends ConsumerWidget {
  const _ResumenTab({required this.asignacionId});
  final int asignacionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reporteAsync = ref.watch(reporteClaseProvider(asignacionId));

    return reporteAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Error: $e'),
        ),
      ),
      data: (reporte) {
        final r = reporte.resumen;
        final promedio = r.promedioAsistencia;
        return RefreshIndicator(
          onRefresh: () async =>
              ref.invalidate(reporteClaseProvider(asignacionId)),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _colorPct(promedio).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Promedio de asistencia',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${r.totalEstudiantes} estudiantes · ${r.totalDiasRegistrados} días registrados',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${promedio.round()}%',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: _colorPct(promedio),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  _StatCard(
                    label: 'Presentes',
                    valor: r.presentes,
                    color: const Color(0xFF10B981),
                  ),
                  _StatCard(
                    label: 'Ausentes',
                    valor: r.ausentes,
                    color: const Color(0xFFEF4444),
                  ),
                  _StatCard(
                    label: 'Tardanzas',
                    valor: r.tardanzas,
                    color: const Color(0xFFF59E0B),
                  ),
                  _StatCard(
                    label: 'Justificados',
                    valor: r.justificados,
                    color: const Color(0xFF3B82F6),
                  ),
                  _StatCard(
                    label: 'Críticos <70%',
                    valor: r.estudiantesCriticos,
                    color: const Color(0xFFEF4444),
                  ),
                  _StatCard(
                    label: 'Registros',
                    valor: r.totalRegistros,
                    color: const Color(0xFF8B5CF6),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Estudiantes',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 10),
              ...reporte.estudiantes.map(
                (est) => _FilaEstudianteResumen(
                  est: est,
                  asignacionId: asignacionId,
                  onCorregido: () {
                    ref.invalidate(reporteClaseProvider(asignacionId));
                    ref.invalidate(asistenciaSemanalProvider);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.valor,
    required this.color,
  });
  final String label;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$valor',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _FilaEstudianteResumen extends StatelessWidget {
  const _FilaEstudianteResumen({
    required this.est,
    required this.asignacionId,
    required this.onCorregido,
  });
  final EstudianteReporteClase est;
  final int asignacionId;
  final VoidCallback onCorregido;

  @override
  Widget build(BuildContext context) {
    final pct = est.porcentajeAsistencia;
    final color = _colorPct(pct);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => _HistorialEstudianteSheet(
          est: est,
          asignacionId: asignacionId,
          onCorregido: onCorregido,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: pct < 70 ? 0.3 : 0.12),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: color.withValues(alpha: 0.6),
              child: Text(
                '${est.estudianteNombres.isNotEmpty ? est.estudianteNombres[0] : ''}${est.estudianteApellidos.isNotEmpty ? est.estudianteApellidos[0] : ''}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    est.nombreCompleto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  Text(
                    est.estudianteCodigo,
                    style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Text(
              '${pct.round()}%',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: color,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

class _HistorialEstudianteSheet extends StatefulWidget {
  const _HistorialEstudianteSheet({
    required this.est,
    required this.asignacionId,
    required this.onCorregido,
  });
  final EstudianteReporteClase est;
  final int asignacionId;
  final VoidCallback onCorregido;

  @override
  State<_HistorialEstudianteSheet> createState() =>
      _HistorialEstudianteSheetState();
}

class _HistorialEstudianteSheetState extends State<_HistorialEstudianteSheet> {
  List<AsistenciaRegistro> _registros = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    try {
      final r = await AsistenciaDocenteService.historialEstudiante(
        matriculaId: widget.est.matriculaId,
        asignacionDocenteId: widget.asignacionId,
      );
      if (mounted) setState(() => _registros = r);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.est.nombreCompleto,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              Text(
                widget.est.estudianteCodigo,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _registros.isEmpty
                    ? const Center(child: Text('Sin registros de asistencia'))
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: _registros.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) => _FilaRegistroEditable(
                          registro: _registros[i],
                          onGuardado: () {
                            _cargar();
                            widget.onCorregido();
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilaRegistroEditable extends StatefulWidget {
  const _FilaRegistroEditable({
    required this.registro,
    required this.onGuardado,
  });
  final AsistenciaRegistro registro;
  final VoidCallback onGuardado;

  @override
  State<_FilaRegistroEditable> createState() => _FilaRegistroEditableState();
}

class _FilaRegistroEditableState extends State<_FilaRegistroEditable> {
  bool _editando = false;
  bool _saving = false;
  late EstadoAsistencia _estadoEdit = widget.registro.estado;
  final _justificacionCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _justificacionCtrl.text = widget.registro.justificacion ?? '';
  }

  Future<void> _guardar() async {
    setState(() => _saving = true);
    try {
      await AsistenciaDocenteService.corregir(
        id: widget.registro.id,
        estado: _estadoEdit,
        justificacion: _justificacionCtrl.text.isEmpty
            ? null
            : _justificacionCtrl.text,
      );
      if (mounted) {
        setState(() => _editando = false);
        widget.onGuardado();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al corregir: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorEstado(widget.registro.estado);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        color: color.withValues(alpha: 0.05),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    widget.registro.estado.labelCorto,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                      color: color,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.registro.estado.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: color,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      '${widget.registro.fecha} · ${widget.registro.horaMarcacion}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  _editando ? Icons.close : Icons.edit_outlined,
                  size: 18,
                ),
                onPressed: () => setState(() => _editando = !_editando),
              ),
            ],
          ),
          if (_editando) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<EstadoAsistencia>(
              initialValue: _estadoEdit,
              isDense: true,
              items: _estadosConfig
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.$1,
                      child: Text(c.$1.label, style: TextStyle(color: c.$2)),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _estadoEdit = v ?? _estadoEdit),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _justificacionCtrl,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Justificación (opcional)',
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _guardar,
                child: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Guardar corrección'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════ PERMISOS ════════════════════════

class _PermisosTab extends ConsumerStatefulWidget {
  const _PermisosTab({required this.asignacionId, required this.fecha});
  final int asignacionId;
  final String fecha;

  @override
  ConsumerState<_PermisosTab> createState() => _PermisosTabState();
}

class _PermisosTabState extends ConsumerState<_PermisosTab> {
  int? _procesandoId;

  Future<void> _aprobar(int id) async {
    setState(() => _procesandoId = id);
    try {
      await AsistenciaDocenteService.cambiarEstadoPermiso(
        id: id,
        estado: 'aprobada',
      );
      ref.invalidate(permisosPendientesProvider(widget.asignacionId));
      ref.invalidate(reporteClaseProvider(widget.asignacionId));
      ref.invalidate(asistenciaSemanalProvider);
      ref.invalidate(misAsignacionesProvider(widget.fecha));
      await ref
          .read(listaDiaProvider.notifier)
          .cargar(widget.asignacionId, widget.fecha);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permiso aprobado y reflejado en la asistencia'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo aprobar el permiso: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _procesandoId = null);
    }
  }

  Future<void> _rechazar(int id) async {
    final motivoCtrl = TextEditingController();
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar solicitud'),
        content: TextField(
          controller: motivoCtrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Motivo del rechazo'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    final motivo = motivoCtrl.text.trim();
    motivoCtrl.dispose();
    if (confirmar != true || motivo.isEmpty) return;

    setState(() => _procesandoId = id);
    try {
      await AsistenciaDocenteService.cambiarEstadoPermiso(
        id: id,
        estado: 'rechazada',
        motivoRechazo: motivo,
      );
      ref.invalidate(permisosPendientesProvider(widget.asignacionId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Solicitud rechazada')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo rechazar el permiso: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _procesandoId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permisosAsync = ref.watch(
      permisosPendientesProvider(widget.asignacionId),
    );

    return permisosAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (permisos) {
        if (permisos.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_none, size: 44, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Sin permisos pendientes',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'No hay solicitudes por revisar para esta materia',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async =>
              ref.invalidate(permisosPendientesProvider(widget.asignacionId)),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: permisos.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final p = permisos[i];
              final motivoLabel = motivosPermiso[p.motivo] ?? p.motivo;
              final ocupado = _procesandoId == p.id;
              final esDiaCompletoGeneral = p.asignacionDocenteId == null;
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).dividerColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.nombreEstudiante,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    if (p.nombrePadre != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Tutor: ${p.nombrePadre!}'
                        '${p.padreTelefono != null && p.padreTelefono!.isNotEmpty ? ' · ${p.padreTelefono!}' : ''}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Chip(
                          label: Text(
                            motivoLabel,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          label: Text(
                            p.fechaAusencia,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          label: Text(
                            esDiaCompletoGeneral
                                ? 'Día completo'
                                : (p.materiaNombre ?? 'Materia puntual'),
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    if (p.descripcion != null && p.descripcion!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        p.descripcion!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: ocupado ? null : () => _aprobar(p.id),
                            icon: ocupado
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check, size: 16),
                            label: const Text('Aprobar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: ocupado ? null : () => _rechazar(p.id),
                            icon: const Icon(
                              Icons.close,
                              size: 16,
                              color: Color(0xFFEF4444),
                            ),
                            label: const Text(
                              'Rechazar',
                              style: TextStyle(color: Color(0xFFEF4444)),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFEF4444)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
