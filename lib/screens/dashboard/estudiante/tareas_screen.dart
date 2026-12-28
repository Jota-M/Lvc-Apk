import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materia_resumen.dart';
import '../../../models/tarea.dart';
import '../../../providers/materias_provider.dart';
import '../../../providers/tareas_provider.dart';
import 'rendir_examen_screen.dart';
import 'tarea_detalle_sheet.dart';
import 'widgets/estudiante_module_ui.dart';

String _claveMateria(String codigo, String nombre) {
  final c = codigo.trim().toLowerCase();
  if (c.isNotEmpty) return c;
  return nombre.trim().toLowerCase();
}

Color _colorMateria(String? hex, Color fallback) =>
    parseHexColor(hex, fallback);

Color _colorEstado(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return const Color(0xFF10B981);
    case EstadoTarea.atrasado:
      return const Color(0xFFEF4444);
    case EstadoTarea.ausente:
      return const Color(0xFF6B7280);
    case EstadoTarea.pendiente:
      return const Color(0xFFF59E0B);
  }
}

String _labelEstado(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return 'Entregado';
    case EstadoTarea.atrasado:
      return 'Atrasado';
    case EstadoTarea.ausente:
      return 'Ausente';
    case EstadoTarea.pendiente:
      return 'Pendiente';
  }
}

String _labelPlural(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return 'Entregadas';
    case EstadoTarea.atrasado:
      return 'Atrasadas';
    case EstadoTarea.ausente:
      return 'Ausentes';
    case EstadoTarea.pendiente:
      return 'Pendientes';
  }
}

IconData _iconoEstado(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return Icons.check_circle_rounded;
    case EstadoTarea.atrasado:
      return Icons.warning_amber_rounded;
    case EstadoTarea.ausente:
      return Icons.person_off_rounded;
    case EstadoTarea.pendiente:
      return Icons.schedule_rounded;
  }
}

class _MateriaTareasGrupo {
  _MateriaTareasGrupo({
    required this.key,
    required this.nombre,
    this.docenteNombre,
    this.colorHex,
    required this.tareas,
  });

  final String key;
  final String nombre;
  final String? docenteNombre;
  final String? colorHex;
  final List<TareaEstudiante> tareas;

  int get total => tareas.length;
  int get pendientes =>
      tareas.where((t) => t.estadoCalculado == EstadoTarea.pendiente).length;
  int get atrasadas =>
      tareas.where((t) => t.estadoCalculado == EstadoTarea.atrasado).length;
  int get entregadas =>
      tareas.where((t) => t.estadoCalculado == EstadoTarea.entregado).length;
  int get ausentes =>
      tareas.where((t) => t.estadoCalculado == EstadoTarea.ausente).length;
  bool get tieneExamenVirtualPendiente => tareas.any(
        (t) => t.esVirtual && t.estadoCalculado != EstadoTarea.entregado,
      );
}

List<_MateriaTareasGrupo> _agruparPorMateria(
  List<MateriaResumen> materias,
  List<TareaEstudiante> tareas,
) {
  final mapa = <String, _MateriaTareasGrupo>{};

  for (final m in materias) {
    final key = _claveMateria(m.materiaCodigo, m.materiaNombre);
    mapa.putIfAbsent(
      key,
      () => _MateriaTareasGrupo(
        key: key,
        nombre: m.materiaNombre,
        docenteNombre: m.docenteNombreCompleto.isNotEmpty
            ? m.docenteNombreCompleto
            : null,
        colorHex: m.materiaColor,
        tareas: [],
      ),
    );
  }

  for (final t in tareas) {
    final key = _claveMateria(t.materiaCodigo, t.materiaNombre);
    final grupo = mapa.putIfAbsent(
      key,
      () => _MateriaTareasGrupo(
        key: key,
        nombre: t.materiaNombre,
        colorHex: t.materiaColor,
        tareas: [],
      ),
    );
    grupo.tareas.add(t);
  }

  final grupos = mapa.values.toList();
  grupos.sort((a, b) {
    final byAtrasadas = b.atrasadas.compareTo(a.atrasadas);
    if (byAtrasadas != 0) return byAtrasadas;
    final byPendientes = b.pendientes.compareTo(a.pendientes);
    if (byPendientes != 0) return byPendientes;
    final byTotal = b.total.compareTo(a.total);
    if (byTotal != 0) return byTotal;
    return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
  });
  return grupos;
}

/// Paso 1 de "Mis Tareas": el estudiante elige primero una materia y luego
/// navega a [MateriaTareasScreen] para ver únicamente las tareas de esa materia.
class TareasScreen extends ConsumerWidget {
  const TareasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final accentIcon = p.isDark ? p.accent : p.accentDark;
    final tareasAsync = ref.watch(tareasProvider);
    final misMateriasAsync = ref.watch(misMateriasProvider);

    void refrescar() {
      ref.invalidate(tareasProvider);
      ref.invalidate(misMateriasProvider);
    }

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Mis Tareas',
                subtitulo: 'Selecciona una materia',
                actions: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: Icon(Icons.refresh_rounded, color: accentIcon),
                    onPressed: refrescar,
                  ),
                ],
              ),
              Expanded(
                child: tareasAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => RefreshIndicator(
                    color: p.accent,
                    onRefresh: () async => refrescar(),
                    child: EstudiantePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudieron cargar las tareas.\n$e',
                      onRetry: refrescar,
                    ),
                  ),
                  data: (data) {
                    final materias =
                        misMateriasAsync.valueOrNull ?? const <MateriaResumen>[];
                    final grupos = _agruparPorMateria(materias, data.tareas);

                    if (grupos.isEmpty) {
                      return RefreshIndicator(
                        color: p.accent,
                        onRefresh: () async => refrescar(),
                        child: const EstudiantePullToRefreshState(
                          icon: Icons.assignment_outlined,
                          mensaje:
                              'No hay materias ni tareas disponibles todavía.',
                        ),
                      );
                    }

                    return RefreshIndicator(
                      color: p.accent,
                      onRefresh: () async => refrescar(),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          if (data.resumen.total > 0) ...[
                            SizedBox(
                              height: 36,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  EstudianteBadgePill(
                                    label:
                                        '${data.resumen.total} ${data.resumen.total == 1 ? 'tarea' : 'tareas'}',
                                    icon: Icons.assignment_rounded,
                                  ),
                                  if (data.resumen.pendientes > 0) ...[
                                    const SizedBox(width: 8),
                                    EstudianteBadgePill(
                                      label:
                                          '${data.resumen.pendientes} ${data.resumen.pendientes == 1 ? 'pendiente' : 'pendientes'}',
                                      color: const Color(0xFFF59E0B),
                                    ),
                                  ],
                                  if (data.resumen.atrasados > 0) ...[
                                    const SizedBox(width: 8),
                                    EstudianteBadgePill(
                                      label:
                                          '${data.resumen.atrasados} ${data.resumen.atrasados == 1 ? 'atrasada' : 'atrasadas'}',
                                      color: const Color(0xFFEF4444),
                                    ),
                                  ],
                                  if (data.resumen.entregados > 0) ...[
                                    const SizedBox(width: 8),
                                    EstudianteBadgePill(
                                      label:
                                          '${data.resumen.entregados} ${data.resumen.entregados == 1 ? 'entregada' : 'entregadas'}',
                                      color: const Color(0xFF10B981),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          EstudianteSectionHeader(
                            icon: Icons.auto_stories_rounded,
                            titulo: 'Tus materias',
                            countLabel: '${grupos.length}',
                          ),
                          const SizedBox(height: 12),
                          ...grupos.map((g) => _MateriaTareasCard(grupo: g)),
                        ],
                      ),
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

class _MateriaTareasCard extends StatelessWidget {
  const _MateriaTareasCard({required this.grupo});

  final _MateriaTareasGrupo grupo;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorMateria(grupo.colorHex, p.accent);
    final hasDocente =
        grupo.docenteNombre != null && grupo.docenteNombre!.trim().isNotEmpty;

    return EstudianteSurfaceCard(
      accentOverride: color,
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MateriaTareasScreen(
            materiaKey: grupo.key,
            materiaNombre: grupo.nombre,
            docenteNombre: grupo.docenteNombre,
            materiaColorHex: grupo.colorHex,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          EstudianteIconBox(
            icon: Icons.assignment_rounded,
            color: color,
            size: 42,
            iconSize: 21,
            borderRadius: 13,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  grupo.nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: p.titleColor,
                    letterSpacing: -0.2,
                  ),
                ),
                if (hasDocente) ...[
                  const SizedBox(height: 2),
                  Text(
                    grupo.docenteNombre!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.subtitleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (grupo.total == 0)
                      EstudianteBadgePill(
                        label: 'Sin tareas',
                        color: p.subtitleColor,
                      )
                    else ...[
                      if (grupo.atrasadas > 0)
                        EstudianteBadgePill(
                          label:
                              '${grupo.atrasadas} ${grupo.atrasadas == 1 ? 'atrasada' : 'atrasadas'}',
                          color: const Color(0xFFEF4444),
                        ),
                      if (grupo.pendientes > 0)
                        EstudianteBadgePill(
                          label:
                              '${grupo.pendientes} ${grupo.pendientes == 1 ? 'pendiente' : 'pendientes'}',
                          color: const Color(0xFFF59E0B),
                        ),
                      if (grupo.entregadas > 0)
                        EstudianteBadgePill(
                          label:
                              '${grupo.entregadas} ${grupo.entregadas == 1 ? 'entregada' : 'entregadas'}',
                          color: const Color(0xFF10B981),
                        ),
                      if (grupo.ausentes > 0)
                        EstudianteBadgePill(
                          label:
                              '${grupo.ausentes} ${grupo.ausentes == 1 ? 'ausente' : 'ausentes'}',
                          color: const Color(0xFF6B7280),
                        ),
                      if (grupo.tieneExamenVirtualPendiente)
                        EstudianteBadgePill(
                          label: 'Examen en línea',
                          icon: Icons.computer_rounded,
                          color: p.accent,
                        ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          EstudianteChevronCircle(color: color),
        ],
      ),
    );
  }
}

/// Paso 2 de "Mis Tareas": muestra el resumen 2x2 y las tareas filtradas
/// exclusivamente para la materia seleccionada.
class MateriaTareasScreen extends ConsumerStatefulWidget {
  const MateriaTareasScreen({
    super.key,
    required this.materiaKey,
    required this.materiaNombre,
    this.docenteNombre,
    this.materiaColorHex,
  });

  final String materiaKey;
  final String materiaNombre;
  final String? docenteNombre;
  final String? materiaColorHex;

  @override
  ConsumerState<MateriaTareasScreen> createState() =>
      _MateriaTareasScreenState();
}

class _MateriaTareasScreenState extends ConsumerState<MateriaTareasScreen> {
  EstadoTarea? _filtro;

  @override
  Widget build(BuildContext context, ) {
    final p = SelectorHijosPalette.of(context);
    final accentIcon = p.isDark ? p.accent : p.accentDark;
    final tareasAsync = ref.watch(tareasProvider);
    final subtitulo = (widget.docenteNombre != null &&
            widget.docenteNombre!.trim().isNotEmpty)
        ? widget.docenteNombre!.trim()
        : 'Tareas y evaluaciones';

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.materiaNombre,
                subtitulo: subtitulo,
                actions: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: Icon(Icons.refresh_rounded, color: accentIcon),
                    onPressed: () => ref.invalidate(tareasProvider),
                  ),
                ],
              ),
              Expanded(
                child: tareasAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => RefreshIndicator(
                    color: p.accent,
                    onRefresh: () async => ref.invalidate(tareasProvider),
                    child: EstudiantePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudieron cargar las tareas.\n$e',
                      onRetry: () => ref.invalidate(tareasProvider),
                    ),
                  ),
                  data: (data) {
                    final tareasMateria = data.tareas
                        .where(
                          (t) =>
                              _claveMateria(t.materiaCodigo, t.materiaNombre) ==
                              widget.materiaKey,
                        )
                        .toList();

                    if (tareasMateria.isEmpty) {
                      return RefreshIndicator(
                        color: p.accent,
                        onRefresh: () async => ref.invalidate(tareasProvider),
                        child: const EstudiantePullToRefreshState(
                          icon: Icons.assignment_outlined,
                          mensaje:
                              'No hay tareas publicadas en esta materia todavía.',
                        ),
                      );
                    }

                    final resumenMateria = ResumenTareas(
                      total: tareasMateria.length,
                      entregados: tareasMateria
                          .where(
                            (t) => t.estadoCalculado == EstadoTarea.entregado,
                          )
                          .length,
                      pendientes: tareasMateria
                          .where(
                            (t) => t.estadoCalculado == EstadoTarea.pendiente,
                          )
                          .length,
                      atrasados: tareasMateria
                          .where(
                            (t) => t.estadoCalculado == EstadoTarea.atrasado,
                          )
                          .length,
                      ausentes: tareasMateria
                          .where(
                            (t) => t.estadoCalculado == EstadoTarea.ausente,
                          )
                          .length,
                    );

                    final visibles = _filtro == null
                        ? tareasMateria
                        : tareasMateria
                            .where((t) => t.estadoCalculado == _filtro)
                            .toList();

                    return RefreshIndicator(
                      color: p.accent,
                      onRefresh: () async => ref.invalidate(tareasProvider),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _ResumenGrid(
                            resumen: resumenMateria,
                            filtroActivo: _filtro,
                            onTap: (estado) {
                              setState(() {
                                _filtro = _filtro == estado ? null : estado;
                              });
                            },
                          ),
                          const SizedBox(height: 18),
                          EstudianteSectionHeader(
                            icon: Icons.assignment_rounded,
                            titulo: _filtro == null
                                ? 'Todas las tareas'
                                : _labelPlural(_filtro!),
                            countLabel: '${visibles.length}',
                            trailing: _filtro != null
                                ? TextButton.icon(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      foregroundColor: accentIcon,
                                    ),
                                    onPressed: () =>
                                        setState(() => _filtro = null),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                    ),
                                    label: const Text(
                                      'Ver todas',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 12),
                          if (visibles.isEmpty)
                            const SelectorHijosStateCard(
                              icon: Icons.filter_list_off_rounded,
                              mensaje: 'No hay tareas en este estado.',
                            )
                          else
                            ...visibles.map((t) => _TareaCard(tarea: t)),
                        ],
                      ),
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
        final color = _colorEstado(estado);
        final seleccionado = filtroActivo == estado;
        final borderColor = color.withValues(
          alpha: seleccionado ? 0.72 : (p.isDark ? 0.25 : 0.18),
        );

        return Material(
          color: seleccionado
              ? Color.alphaBlend(
                  color.withValues(alpha: p.isDark ? 0.16 : 0.08),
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
                        : color.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  EstudianteIconBox(
                    icon: _iconoEstado(estado),
                    color: color,
                    size: 36,
                    iconSize: 19,
                    borderRadius: 11,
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
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _labelPlural(estado),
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

class _TareaCard extends ConsumerWidget {
  const _TareaCard({required this.tarea});
  final TareaEstudiante tarea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorEstado(tarea.estadoCalculado);
    final iconColor = tarea.esVirtual ? p.accent : color;

    return EstudianteSurfaceCard(
      accentOverride: color,
      padding: const EdgeInsets.all(14),
      onTap: () async {
        final actualizado = await mostrarDetalleTarea(context, tarea);
        if (actualizado == true) {
          ref.invalidate(tareasProvider);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EstudianteIconBox(
                icon: tarea.esVirtual
                    ? Icons.quiz_rounded
                    : _iconoEstado(tarea.estadoCalculado),
                color: iconColor,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tarea.evaluacionNombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: p.titleColor,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${tarea.materiaNombre} · ${tarea.dimensionNombre}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.subtitleColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        EstudianteBadgePill(
                          label: _labelEstado(tarea.estadoCalculado),
                          color: color,
                        ),
                        if (tarea.esVirtual)
                          EstudianteBadgePill(
                            label: 'En Línea',
                            icon: Icons.computer_rounded,
                            color: p.accent,
                          ),
                        if (tarea.permiteEntregaArchivo && !tarea.esVirtual)
                          if (tarea.tieneEntregaArchivo)
                            const EstudianteBadgePill(
                              label: 'Archivo subido',
                              icon: Icons.cloud_done_rounded,
                              color: Color(0xFF10B981),
                            )
                          else if (tarea.estadoCalculado !=
                              EstadoTarea.entregado)
                            EstudianteBadgePill(
                              label: 'Entrega en plataforma',
                              icon: Icons.upload_file_rounded,
                              color: p.accent,
                            ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (tarea.fechaLimite != null) ...[
                          Icon(
                            Icons.event_outlined,
                            size: 13.5,
                            color: p.subtitleColor,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _fechaLimiteLabel(tarea),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.subtitleColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        if (tarea.puntajeObtenido != null) ...[
                          const Spacer(),
                          Text(
                            '${tarea.puntajeObtenido!.toStringAsFixed(1)}/${tarea.puntajeMaximo.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: color,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EstudianteChevronCircle(color: color),
            ],
          ),
          if (tarea.esVirtual &&
              tarea.estadoCalculado != EstadoTarea.entregado) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.isDark ? Colors.black : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context)
                      .push(
                    MaterialPageRoute(
                      builder: (_) => RendirExamenScreen(
                        evaluacionId: tarea.evaluacionId,
                        evaluacionNombre: tarea.evaluacionNombre,
                      ),
                    ),
                  )
                      .then((_) {
                    ref.invalidate(tareasProvider);
                  });
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 19),
                label: const Text(
                  'Rendir Examen Virtual',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _fechaLimiteLabel(TareaEstudiante t) {
    final dias = t.diasRestantes;
    if (t.estadoCalculado == EstadoTarea.entregado) return 'Entregado';
    if (dias == null) return _fmtFecha(t.fechaLimite!);
    if (dias < 0) {
      return 'Venció hace ${dias.abs()} día${dias.abs() == 1 ? '' : 's'}';
    }
    if (dias == 0) return 'Vence hoy';
    if (dias == 1) return 'Vence mañana';
    return 'Vence en $dias días';
  }

  String _fmtFecha(String fecha) {
    try {
      final d = DateTime.parse(fecha);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return fecha;
    }
  }
}
