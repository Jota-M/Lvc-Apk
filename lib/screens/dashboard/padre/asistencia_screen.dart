import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../models/padre_asistencia.dart';
import '../../../providers/padre_asistencia_provider.dart';
import 'solicitar_permiso_screen.dart';

Color _colorPorPorcentaje(double pct) {
  if (pct >= 85) return const Color(0xFF10B981);
  if (pct >= 70) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

/// Asistencia de un hijo puntual — mismo patrón de 3 pestañas que usa
/// la web (Resumen / Historial / Permisos), consumiendo las mismas
/// rutas genéricas de asistenciaRoutes.js con el matricula_id / estudiante_id
/// del hijo (ver PadreAsistenciaService).
class AsistenciaScreen extends StatelessWidget {
  const AsistenciaScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context) {
    if (hijo.matriculaId == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Asistencia · ${hijo.nombres}')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Este estudiante no tiene una matrícula activa en el período actual.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Asistencia · ${hijo.nombres}'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Resumen'),
              Tab(text: 'Historial'),
              Tab(text: 'Permisos'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ResumenTab(matriculaId: hijo.matriculaId!),
            _HistorialTab(matriculaId: hijo.matriculaId!),
            _PermisosTab(hijo: hijo),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// RESUMEN
// ─────────────────────────────────────────────────────────────

class _ResumenTab extends ConsumerWidget {
  const _ResumenTab({required this.matriculaId});
  final int matriculaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resumenAsync = ref.watch(resumenAsistenciaHijoProvider(matriculaId));

    return resumenAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar la asistencia: $e')),
      data: (resumen) {
        if (resumen.porMateria.isEmpty) {
          return const Center(child: Text('Todavía no hay registros de asistencia.'));
        }
        final criticas = resumen.porMateria.where((m) => m.porcentajeAsistencia < 70).length;

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(resumenAsistenciaHijoProvider(matriculaId)),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ResumenGeneralCard(
                promedio: resumen.porcentajeGlobal,
                criticas: criticas,
                total: resumen.porMateria.length,
              ),
              const SizedBox(height: 16),
              ...resumen.porMateria.map((m) => _MateriaAsistenciaCard(item: m)),
            ],
          ),
        );
      },
    );
  }
}

class _ResumenGeneralCard extends StatelessWidget {
  const _ResumenGeneralCard({required this.promedio, required this.criticas, required this.total});
  final double promedio;
  final int criticas;
  final int total;

  @override
  Widget build(BuildContext context) {
    final color = _colorPorPorcentaje(promedio);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          _AnilloPorcentaje(porcentaje: promedio, color: color, size: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Asistencia general', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  '$total materia${total == 1 ? '' : 's'} registrada${total == 1 ? '' : 's'}',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                ),
                if (criticas > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 15, color: Color(0xFFEF4444)),
                      const SizedBox(width: 4),
                      Text(
                        '$criticas con asistencia crítica (<70%)',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFEF4444)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MateriaAsistenciaCard extends StatelessWidget {
  const _MateriaAsistenciaCard({required this.item});
  final ResumenPorMateria item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = _colorPorPorcentaje(item.porcentajeAsistencia);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.1 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AnilloPorcentaje(porcentaje: item.porcentajeAsistencia, color: color, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  '${item.totalClases} clase${item.totalClases == 1 ? '' : 's'} registrada${item.totalClases == 1 ? '' : 's'}',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (item.presentes > 0) _MiniChip('Presente', item.presentes, const Color(0xFF16A34A)),
                    if (item.ausentes > 0) _MiniChip('Ausente', item.ausentes, const Color(0xFFDC2626)),
                    if (item.tardanzas > 0) _MiniChip('Tardanza', item.tardanzas, const Color(0xFFD97706)),
                    if (item.justificados > 0) _MiniChip('Justif.', item.justificados, const Color(0xFF2563EB)),
                    if (item.faltasParciales > 0) _MiniChip('F. parcial', item.faltasParciales, const Color(0xFF7C3AED)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip(this.label, this.count, this.color);
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text('$label $count', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class _AnilloPorcentaje extends StatelessWidget {
  const _AnilloPorcentaje({required this.porcentaje, required this.color, required this.size});
  final double porcentaje;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size(size, size), painter: _AnilloPainter(progreso: porcentaje / 100, color: color)),
          Text(
            '${porcentaje.toStringAsFixed(0)}%',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: size * 0.22, color: color),
          ),
        ],
      ),
    );
  }
}

class _AnilloPainter extends CustomPainter {
  _AnilloPainter({required this.progreso, required this.color});
  final double progreso;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.09;
    final center = size.center(Offset.zero);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progreso.clamp(0, 1), false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _AnilloPainter oldDelegate) =>
      oldDelegate.progreso != progreso || oldDelegate.color != color;
}

// ─────────────────────────────────────────────────────────────
// HISTORIAL
// ─────────────────────────────────────────────────────────────

class _HistorialTab extends ConsumerWidget {
  const _HistorialTab({required this.matriculaId});
  final int matriculaId;

  static const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

  String _formatFecha(String fecha) {
    try {
      final date = DateTime.parse(fecha);
      return '${_dias[date.weekday - 1]} ${date.day} ${_meses[date.month - 1]}';
    } catch (_) {
      return fecha;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historialAsync = ref.watch(historialAsistenciaHijoProvider(matriculaId));
    final filtros = ref.watch(filtrosHistorialHijoProvider(matriculaId));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FiltroChip(
                  label: 'Todos',
                  activo: filtros.estado == null,
                  onTap: () => ref.read(filtrosHistorialHijoProvider(matriculaId).notifier).state =
                      filtros.copyWith(limpiarEstado: true, page: 1),
                ),
                for (final e in const ['ausente', 'tardanza', 'justificado', 'falta_parcial'])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _FiltroChip(
                      label: EstadoAsistenciaInfo.of(e).label,
                      activo: filtros.estado == e,
                      onTap: () => ref.read(filtrosHistorialHijoProvider(matriculaId).notifier).state =
                          filtros.copyWith(estado: e, page: 1),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: historialAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error al cargar el historial: $e')),
            data: (resp) {
              if (resp.asistencias.isEmpty) {
                return const Center(child: Text('No hay registros de asistencia todavía.'));
              }
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(historialAsistenciaHijoProvider(matriculaId)),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: resp.asistencias.length + (resp.paginacion.totalPages > filtros.page ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= resp.asistencias.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: OutlinedButton(
                            onPressed: () => ref.read(filtrosHistorialHijoProvider(matriculaId).notifier).state =
                                filtros.copyWith(page: filtros.page + 1),
                            child: const Text('Cargar más'),
                          ),
                        ),
                      );
                    }
                    return _DetalleItem(item: resp.asistencias[i], formatFecha: _formatFecha);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FiltroChip extends StatelessWidget {
  const _FiltroChip({required this.label, required this.activo, required this.onTap});
  final String label;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final marca = theme.colorScheme.primary;
    return ChoiceChip(
      label: Text(label),
      selected: activo,
      selectedColor: marca.withValues(alpha: theme.brightness == Brightness.dark ? 0.28 : 0.15),
      side: BorderSide(color: activo ? marca : theme.dividerColor),
      labelStyle: TextStyle(color: activo ? marca : null, fontWeight: activo ? FontWeight.w800 : FontWeight.w500),
      onSelected: (_) => onTap(),
    );
  }
}

class _DetalleItem extends StatelessWidget {
  const _DetalleItem({required this.item, required this.formatFecha});
  final AsistenciaHijoItem item;
  final String Function(String) formatFecha;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = EstadoAsistenciaInfo.of(item.estado);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 44,
            decoration: BoxDecoration(color: info.color, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  formatFecha(item.fecha) + (item.horaMarcacion != null ? ' · ${item.horaMarcacion}' : ''),
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500),
                ),
                if (item.tienePermiso && item.permisoCodigo != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Permiso ${item.permisoCodigo}',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: info.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Text(info.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: info.color)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// PERMISOS
// ─────────────────────────────────────────────────────────────

class _PermisosTab extends ConsumerWidget {
  const _PermisosTab({required this.hijo});
  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permisosAsync = ref.watch(permisosHijoProvider(hijo.estudianteId));
    final estadoFiltro = ref.watch(filtroEstadoPermisosHijoProvider(hijo.estudianteId));
    final List<ResumenPorMateria> materiasCargadas = hijo.matriculaId != null
        ? (ref.watch(resumenAsistenciaHijoProvider(hijo.matriculaId!)).valueOrNull?.porMateria ?? const [])
        : const [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final materias = <(int, String)>[
            for (final m in materiasCargadas) (m.asignacionId, m.materiaNombre),
          ];
          final creado = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => SolicitarPermisoScreen(hijo: hijo, materiasDisponibles: materias)),
          );
          if (creado == true) {
            ref.invalidate(permisosHijoProvider(hijo.estudianteId));
          }
        },
        icon: const Icon(Icons.note_add_outlined),
        label: const Text('Solicitar permiso'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FiltroChip(
                    label: 'Todos',
                    activo: estadoFiltro == null,
                    onTap: () => ref.read(filtroEstadoPermisosHijoProvider(hijo.estudianteId).notifier).state = null,
                  ),
                  for (final e in const ['pendiente', 'aprobada', 'rechazada', 'cancelada'])
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FiltroChip(
                        label: EstadoPermisoInfo.of(e).label,
                        activo: estadoFiltro == e,
                        onTap: () => ref.read(filtroEstadoPermisosHijoProvider(hijo.estudianteId).notifier).state = e,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: permisosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error al cargar los permisos: $e')),
              data: (resp) {
                if (resp.solicitudes.isEmpty) {
                  return const Center(child: Text('Todavía no solicitaste ningún permiso para este hijo.'));
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(permisosHijoProvider(hijo.estudianteId)),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                    itemCount: resp.solicitudes.length,
                    itemBuilder: (context, i) => _PermisoCard(
                      solicitud: resp.solicitudes[i],
                      estudianteId: hijo.estudianteId,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PermisoCard extends ConsumerWidget {
  const _PermisoCard({required this.solicitud, required this.estudianteId});
  final SolicitudPermisoHijo solicitud;
  final int estudianteId;

  String _formatFecha(String fecha) {
    try {
      final d = DateTime.parse(fecha);
      const meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
      return '${d.day} ${meses[d.month - 1]} ${d.year}';
    } catch (_) {
      return fecha;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final info = EstadoPermisoInfo.of(solicitud.estado);
    final motivo = MotivoPermiso.porValue(solicitud.motivo);
    final enviando = ref.watch(permisoActionsProvider);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (motivo != null) Text(motivo.icono, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  motivo?.label ?? solicitud.motivo,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: info.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Text(info.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: info.color)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatFecha(solicitud.fechaAusencia) +
                (solicitud.esDiaCompleto
                    ? ' · Día completo'
                    : ' · ${solicitud.horaInicio ?? ''} – ${solicitud.horaFin ?? ''}') +
                (solicitud.materiaNombre != null ? ' · ${solicitud.materiaNombre}' : ''),
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          if (solicitud.descripcion != null && solicitud.descripcion!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(solicitud.descripcion!, style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.8))),
          ],
          if (solicitud.estado == 'rechazada' && solicitud.motivoRechazo != null) ...[
            const SizedBox(height: 6),
            Text(
              'Motivo de rechazo: ${solicitud.motivoRechazo}',
              style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
            ),
          ],
          if (solicitud.estado == 'pendiente') ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: enviando
                    ? null
                    : () async {
                  final confirmar = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Cancelar solicitud'),
                      content: const Text('¿Seguro que querés cancelar esta solicitud de permiso?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
                        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sí, cancelar')),
                      ],
                    ),
                  );
                  if (confirmar == true) {
                    await ref
                        .read(permisoActionsProvider.notifier)
                        .cancelar(solicitud.id, estudianteId: estudianteId);
                  }
                },
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Cancelar'),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}