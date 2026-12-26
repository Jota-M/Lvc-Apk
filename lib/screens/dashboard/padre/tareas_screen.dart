import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../models/notas_docente.dart' show dimensionesConfig;
import '../../../models/padre_tareas.dart';
import '../../../providers/padre_notas_provider.dart';
import '../../../providers/padre_tareas_provider.dart';
import '../../../widgets/selector_hijos_layout.dart';

const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String? _formatFechaCorta(String? f) {
  if (f == null) return null;
  try {
    final d = DateTime.parse(f);
    return '${d.day} ${_meses[d.month - 1]} ${d.year}';
  } catch (_) {
    return f;
  }
}

String _subtituloHijo(Hijo hijo) {
  final gradoParalelo = [hijo.grado, hijo.paralelo]
      .where((e) => e != null && e.trim().isNotEmpty)
      .join(' - ');
  return [hijo.nombreCorto, if (gradoParalelo.isNotEmpty) gradoParalelo]
      .join(' · ');
}

/// Tareas/evaluaciones de un hijo puntual — mismo estilo visual unificado
/// que el selector de hijos y asistencia (celeste en claro, ámbar en oscuro).
class TareasScreen extends ConsumerWidget {
  const TareasScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final subtitulo = _subtituloHijo(hijo);

    if (hijo.periodoAcademicoId == null || hijo.matriculaId == null) {
      return Scaffold(
        backgroundColor: p.bgColor,
        body: SubtleWavesBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                PadreModuleTopBar(
                  titulo: 'Tareas',
                  subtitulo: subtitulo,
                  trailingIcon: Icons.assignment_rounded,
                ),
                const Expanded(
                  child: SelectorHijosStateCard(
                    icon: Icons.assignment_late_outlined,
                    mensaje:
                        'Tu hijo no tiene una matrícula activa en el período actual.',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final periodosAsync = ref.watch(
      periodosEvaluacionHijoProvider(hijo.periodoAcademicoId!),
    );
    final periodoSeleccionado = ref.watch(
      periodoSeleccionadoHijoProvider(hijo.estudianteId),
    );

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Tareas',
                subtitulo: subtitulo,
                trailingIcon: Icons.assignment_rounded,
              ),
              Expanded(
                child: periodosAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => SelectorHijosStateCard(
                    icon: Icons.cloud_off_rounded,
                    mensaje: 'No se pudieron cargar los trimestres.',
                    onRetry: () => ref.invalidate(
                      periodosEvaluacionHijoProvider(hijo.periodoAcademicoId!),
                    ),
                  ),
                  data: (periodos) {
                    if (periodos.isEmpty) {
                      return const SelectorHijosStateCard(
                        icon: Icons.calendar_today_outlined,
                        mensaje: 'Todavía no hay trimestres configurados.',
                      );
                    }
                    if (periodoSeleccionado == null) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        ref
                            .read(
                              periodoSeleccionadoHijoProvider(
                                hijo.estudianteId,
                              ).notifier,
                            )
                            .state = periodos.first.id;
                      });
                    }

                    return Column(
                      children: [
                        SizedBox(
                          height: 48,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            itemCount: periodos.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final periodo = periodos[i];
                              final activo = periodo.id == periodoSeleccionado;
                              return PadreFilterPill(
                                label: periodo.nombre,
                                selected: activo,
                                onTap: () => ref
                                    .read(
                                      periodoSeleccionadoHijoProvider(
                                        hijo.estudianteId,
                                      ).notifier,
                                    )
                                    .state = periodo.id,
                              );
                            },
                          ),
                        ),
                        Expanded(
                          child: periodoSeleccionado == null
                              ? const SizedBox.shrink()
                              : _TareasDelHijo(
                                  matriculaId: hijo.matriculaId!,
                                  periodoEvaluacionId: periodoSeleccionado,
                                  estudianteId: hijo.estudianteId,
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TareasDelHijo extends ConsumerWidget {
  const _TareasDelHijo({
    required this.matriculaId,
    required this.periodoEvaluacionId,
    required this.estudianteId,
  });

  final int matriculaId;
  final int periodoEvaluacionId;
  final int estudianteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final tareasAsync = ref.watch(
      tareasHijoProvider((matriculaId, periodoEvaluacionId)),
    );

    return tareasAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
      error: (e, _) => SelectorHijosStateCard(
        icon: Icons.error_outline_rounded,
        mensaje: 'No se pudieron cargar las tareas.',
        onRetry: () => ref.invalidate(
          tareasHijoProvider((matriculaId, periodoEvaluacionId)),
        ),
      ),
      data: (resp) => _ListaTareas(
        resp: resp,
        estudianteId: estudianteId,
        matriculaId: matriculaId,
        periodoEvaluacionId: periodoEvaluacionId,
      ),
    );
  }
}

class _ListaTareas extends ConsumerWidget {
  const _ListaTareas({
    required this.resp,
    required this.estudianteId,
    required this.matriculaId,
    required this.periodoEvaluacionId,
  });

  final TareasHijoResponse resp;
  final int estudianteId;
  final int matriculaId;
  final int periodoEvaluacionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final filtros = ref.watch(filtrosTareasHijoProvider(estudianteId));
    final notifier = ref.read(filtrosTareasHijoProvider(estudianteId).notifier);

    final materias = {for (final t in resp.tareas) t.materiaNombre}.toList()
      ..sort();

    var lista = resp.tareas;
    if (filtros.estado != null) {
      lista = lista.where((t) => t.estadoCalculado == filtros.estado).toList();
    }
    if (filtros.materia != null) {
      lista = lista.where((t) => t.materiaNombre == filtros.materia).toList();
    }
    if (filtros.busqueda.trim().isNotEmpty) {
      final b = filtros.busqueda.trim().toLowerCase();
      lista = lista
          .where(
            (t) =>
                t.evaluacionNombre.toLowerCase().contains(b) ||
                t.materiaNombre.toLowerCase().contains(b),
          )
          .toList();
    }

    return RefreshIndicator(
      color: p.accent,
      onRefresh: () async => ref.invalidate(
        tareasHijoProvider((matriculaId, periodoEvaluacionId)),
      ),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _ResumenGrid(
            resumen: resp.resumen,
            filtroActivo: filtros.estado,
            onTap: (e) {
              notifier.state = filtros.estado == e
                  ? filtros.copyWith(limpiarEstado: true)
                  : filtros.copyWith(estado: e);
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: p.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: p.isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : p.accent.withValues(alpha: 0.16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.isDark
                            ? Colors.black.withValues(alpha: 0.30)
                            : const Color(0xFF0288D1).withValues(alpha: 0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    onChanged: (v) =>
                        notifier.state = filtros.copyWith(busqueda: v),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.titleColor,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      hintText: 'Buscar evaluación...',
                      hintStyle: TextStyle(
                        fontSize: 13.5,
                        color: p.subtitleColor.withValues(alpha: 0.7),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: p.isDark ? p.accent : p.accentDark,
                      ),
                      suffixIcon: filtros.busqueda.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: p.subtitleColor,
                              ),
                              onPressed: () => notifier.state =
                                  filtros.copyWith(busqueda: ''),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              if (filtros.hayFiltros) ...[
                const SizedBox(width: 8),
                Material(
                  color: const Color(0xFFEF4444).withValues(
                    alpha: p.isDark ? 0.18 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => notifier.state = FiltrosTareas.vacio,
                    child: const Padding(
                      padding: EdgeInsets.all(11),
                      child: Icon(
                        Icons.filter_alt_off_rounded,
                        size: 20,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (materias.length > 1) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MateriaChip(
                    label: 'Todas las materias',
                    activo: filtros.materia == null,
                    onTap: () =>
                        notifier.state = filtros.copyWith(limpiarMateria: true),
                  ),
                  for (final m in materias)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _MateriaChip(
                        label: m,
                        activo: filtros.materia == m,
                        onTap: () =>
                            notifier.state = filtros.copyWith(materia: m),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (lista.isEmpty)
            SelectorHijosStateCard(
              icon: Icons.assignment_outlined,
              mensaje: filtros.hayFiltros
                  ? 'No hay tareas con estos filtros.'
                  : 'No hay evaluaciones publicadas para este trimestre.',
            )
          else
            ...lista.map((t) => _TarjetaTarea(tarea: t)),
        ],
      ),
    );
  }
}

class _MateriaChip extends StatelessWidget {
  const _MateriaChip({
    required this.label,
    required this.activo,
    required this.onTap,
  });
  final String label;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PadreFilterPill(label: label, selected: activo, onTap: onTap);
  }
}

class _ResumenGrid extends StatelessWidget {
  const _ResumenGrid({
    required this.resumen,
    required this.filtroActivo,
    required this.onTap,
  });
  final ResumenTareas resumen;
  final EstadoTarea? filtroActivo;
  final void Function(EstadoTarea) onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final stats = [
      (EstadoTarea.pendiente, resumen.pendientes),
      (EstadoTarea.atrasado, resumen.atrasados),
      (EstadoTarea.entregado, resumen.entregados),
      (EstadoTarea.ausente, resumen.ausentes),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.05,
      children: stats.map((s) {
        final (estado, valor) = s;
        final cfg = estadoTareaConfig[estado]!;
        final seleccionado = filtroActivo == estado;
        final borderColor = cfg.color.withValues(
          alpha: seleccionado ? 0.72 : (p.isDark ? 0.25 : 0.18),
        );

        return Material(
          color: seleccionado
              ? Color.alphaBlend(
                  cfg.color.withValues(alpha: p.isDark ? 0.16 : 0.08),
                  p.cardBg,
                )
              : p.cardBg,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => onTap(estado),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: borderColor,
                  width: seleccionado ? 1.8 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.isDark
                        ? Colors.black.withValues(alpha: 0.30)
                        : cfg.color.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cfg.color.withValues(
                        alpha: p.isDark ? 0.20 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Center(
                      child: Text(
                        cfg.icono,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$valor',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                            height: 1.05,
                            color: cfg.color,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${cfg.label}${valor == 1 ? '' : 's'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.subtitleColor,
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
      }).toList(),
    );
  }
}

class _TarjetaTarea extends StatefulWidget {
  const _TarjetaTarea({required this.tarea});
  final TareaHijo tarea;

  @override
  State<_TarjetaTarea> createState() => _TarjetaTareaState();
}

class _TarjetaTareaState extends State<_TarjetaTarea> {
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final t = widget.tarea;
    final cfg = estadoTareaConfig[t.estadoCalculado]!;
    final dimCfg = t.dimensionCodigo != null
        ? dimensionesConfig[t.dimensionCodigo]
        : null;
    final colorDias = colorDiasRestantes(t.diasRestantes, t.estadoCalculado);
    final hayDetalle =
        (t.descripcion?.isNotEmpty ?? false) ||
        (t.instrucciones?.isNotEmpty ?? false) ||
        (t.observacionDocente?.isNotEmpty ?? false) ||
        t.notaSobre100 != null;
    final borderColor = _expandido
        ? cfg.color.withValues(alpha: 0.48)
        : (p.isDark
            ? Colors.white.withValues(alpha: 0.14)
            : p.accent.withValues(alpha: 0.12));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : const Color(0xFF0288D1).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: hayDetalle
                  ? () => setState(() => _expandido = !_expandido)
                  : null,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cfg.color.withValues(
                        alpha: p.isDark ? 0.22 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: cfg.color.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        cfg.icono,
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              t.evaluacionNombre,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: p.titleColor,
                              ),
                            ),
                            _Badge(cfg.label, cfg.color),
                            if (t.tipo != null)
                              _Badge(
                                tiposEvaluacionLabels[t.tipo] ?? t.tipo!,
                                p.subtitleColor,
                                sutil: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 3,
                          children: [
                            Text(
                              t.materiaNombre,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.subtitleColor,
                              ),
                            ),
                            if (dimCfg != null)
                              _Badge(dimCfg.label, Color(dimCfg.colorHex)),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            if (t.fechaLimite != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.event_rounded,
                                    size: 13,
                                    color: colorDias,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '${formatDiasRestantes(t.diasRestantes)} (${_formatFechaCorta(t.fechaLimite) ?? ''})',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: colorDias,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            if (t.notaSobre100 != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: cfg.color.withValues(
                                    alpha: p.isDark ? 0.20 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${t.notaSobre100}/100',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    color: cfg.color,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Ver detalle',
                        icon: Icon(
                          Icons.open_in_new_rounded,
                          size: 17,
                          color: p.isDark ? p.accent : p.accentDark,
                        ),
                        onPressed: () => _abrirDetalle(context, t),
                      ),
                      if (hayDetalle)
                        Icon(
                          _expandido
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          size: 20,
                          color: p.subtitleColor,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (_expandido) ...[
              Divider(
                height: 22,
                color: p.isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : const Color(0xFFE3ECF5),
              ),
              if (t.descripcion?.isNotEmpty ?? false) ...[
                const _MiniLabel('Descripción'),
                Text(
                  t.descripcion!,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: p.subtitleColor,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (t.instrucciones?.isNotEmpty ?? false) ...[
                const _MiniLabel('Instrucciones'),
                Text(
                  t.instrucciones!,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: p.subtitleColor,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (t.observacionDocente?.isNotEmpty ?? false) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: p.isDark ? 0.10 : 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: p.accent.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OBSERVACIÓN DEL DOCENTE',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: p.isDark ? p.accent : p.accentDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '"${t.observacionDocente}"',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: p.titleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _abrirDetalle(BuildContext context, TareaHijo tarea) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => DetalleTareaScreen(tarea: tarea)));
  }
}

class _MiniLabel extends StatelessWidget {
  const _MiniLabel(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        texto.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: p.subtitleColor.withValues(alpha: 0.8),
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.color, {this.sutil = false});
  final String label;
  final Color color;
  final bool sutil;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: sutil ? 0.10 : (isDark ? 0.22 : 0.13)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// DETALLE COMPLETO — adjuntos + rúbrica
// ─────────────────────────────────────────────────────────────

/// Pantalla de detalle de una evaluación puntual con la paleta unificada.
class DetalleTareaScreen extends ConsumerWidget {
  const DetalleTareaScreen({super.key, required this.tarea});
  final TareaHijo tarea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final cfg = estadoTareaConfig[tarea.estadoCalculado]!;
    final dimCfg = tarea.dimensionCodigo != null
        ? dimensionesConfig[tarea.dimensionCodigo]
        : null;
    final detalleAsync = ref.watch(
      detalleEvaluacionProvider(tarea.evaluacionId),
    );

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: tarea.evaluacionNombre,
                subtitulo: tarea.materiaNombre,
                trailingIcon: Icons.assignment_outlined,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: p.isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : p.accent.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              tarea.materiaNombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: p.titleColor,
                              ),
                            ),
                          ),
                          if (dimCfg != null) ...[
                            const SizedBox(width: 8),
                            _Badge(dimCfg.label, Color(dimCfg.colorHex)),
                          ],
                          const SizedBox(width: 8),
                          _Badge(cfg.label, cfg.color),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    detalleAsync.when(
                      loading: () => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: CircularProgressIndicator(color: p.accent),
                        ),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                      data: (detalle) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if ((detalle.descripcion?.isNotEmpty ?? false) ||
                              (detalle.instrucciones?.isNotEmpty ?? false)) ...[
                            if (detalle.descripcion?.isNotEmpty ?? false) ...[
                              const _MiniLabel('Descripción'),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: p.cardBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: p.isDark
                                        ? Colors.white.withValues(alpha: 0.14)
                                        : p.accent.withValues(alpha: 0.12),
                                  ),
                                ),
                                child: Text(
                                  detalle.descripcion!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.45,
                                    color: p.titleColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (detalle.instrucciones?.isNotEmpty ?? false) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: p.accent.withValues(
                                    alpha: p.isDark ? 0.10 : 0.06,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: p.accent.withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'INSTRUCCIONES DEL DOCENTE',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.4,
                                        color: p.isDark
                                            ? p.accent
                                            : p.accentDark,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      detalle.instrucciones!,
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.45,
                                        color: p.titleColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ],

                          if (detalle.fotoUrl != null ||
                              detalle.pdfUrl != null) ...[
                            const _MiniLabel('Archivos adjuntos'),
                            if (detalle.fotoUrl != null) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  detalle.fotoUrl!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (detalle.pdfUrl != null)
                              OutlinedButton.icon(
                                onPressed: () {},
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFEF4444),
                                  side: const BorderSide(
                                    color: Color(0xFFEF4444),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.picture_as_pdf_outlined,
                                ),
                                label: Text(
                                  detalle.pdfNombre ??
                                      'Abrir PDF de instrucciones',
                                ),
                              ),
                            const SizedBox(height: 16),
                          ],

                          if (detalle.rubrica.isNotEmpty) ...[
                            const _MiniLabel('Rúbrica de evaluación'),
                            _TablaRubrica(
                              criterios: detalle.rubrica,
                              puntajeMax: tarea.puntajeMaximo,
                            ),
                            const SizedBox(height: 16),
                          ],
                        ],
                      ),
                    ),

                    if (tarea.notaSobre100 != null ||
                        (tarea.observacionDocente?.isNotEmpty ?? false)) ...[
                      const _MiniLabel('Resultado'),
                      if (tarea.notaSobre100 != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: cfg.color,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${tarea.notaSobre100}',
                                style: const TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const Text(
                                'sobre 100 puntos',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${tarea.puntajeObtenido ?? '—'} / ${tarea.puntajeMaximo} pts',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (tarea.observacionDocente?.isNotEmpty ?? false)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: p.accent.withValues(
                              alpha: p.isDark ? 0.10 : 0.06,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: p.accent.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'OBSERVACIÓN DEL DOCENTE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: p.isDark ? p.accent : p.accentDark,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '"${tarea.observacionDocente}"',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  color: p.titleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],

                    const _MiniLabel('Datos de la evaluación'),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.35,
                      children: [
                        _DatoCard('Puntaje máximo', '${tarea.puntajeMaximo} pts'),
                        _DatoCard('Peso en dimensión', '×${tarea.pesoEnDimension}'),
                        _DatoCard('Período', tarea.periodoNombre),
                        _DatoCard(
                          'Publicado el',
                          _formatFechaCorta(tarea.publicadoEn) ?? '—',
                        ),
                      ],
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

class _DatoCard extends StatelessWidget {
  const _DatoCard(this.label, this.valor);
  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: p.isDark
              ? Colors.white.withValues(alpha: 0.14)
              : p.accent.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: p.subtitleColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: p.titleColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _TablaRubrica extends StatelessWidget {
  const _TablaRubrica({required this.criterios, required this.puntajeMax});
  final List<CriterioRubrica> criterios;
  final double puntajeMax;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final ordenados = [...criterios]
      ..sort((a, b) => a.orden.compareTo(b.orden));

    return Column(
      children: ordenados.map((c) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: p.isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : p.accent.withValues(alpha: 0.14),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.criterio,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: p.titleColor,
                      ),
                    ),
                  ),
                  Text(
                    '${c.puntosPosibles} pts',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: p.isDark ? p.accent : p.accentDark,
                    ),
                  ),
                ],
              ),
              if (c.descripcion?.isNotEmpty ?? false) ...[
                const SizedBox(height: 4),
                Text(
                  c.descripcion!,
                  style: TextStyle(fontSize: 12, color: p.subtitleColor),
                ),
              ],
              if ([
                c.nivelExcelente,
                c.nivelBueno,
                c.nivelBasico,
                c.nivelInsuficiente,
              ].any((n) => n?.isNotEmpty ?? false)) ...[
                const SizedBox(height: 8),
                if (c.nivelExcelente?.isNotEmpty ?? false)
                  _NivelRow(
                    'Excelente',
                    c.nivelExcelente!,
                    const Color(0xFF10B981),
                  ),
                if (c.nivelBueno?.isNotEmpty ?? false)
                  _NivelRow('Bueno', c.nivelBueno!, const Color(0xFF3B82F6)),
                if (c.nivelBasico?.isNotEmpty ?? false)
                  _NivelRow('Básico', c.nivelBasico!, const Color(0xFFF59E0B)),
                if (c.nivelInsuficiente?.isNotEmpty ?? false)
                  _NivelRow(
                    'Insuficiente',
                    c.nivelInsuficiente!,
                    const Color(0xFFEF4444),
                  ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _NivelRow extends StatelessWidget {
  const _NivelRow(this.nivel, this.texto, this.color);
  final String nivel;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontSize: 11.5, color: p.subtitleColor),
          children: [
            TextSpan(
              text: '$nivel: ',
              style: TextStyle(fontWeight: FontWeight.w800, color: color),
            ),
            TextSpan(text: texto),
          ],
        ),
      ),
    );
  }
}
