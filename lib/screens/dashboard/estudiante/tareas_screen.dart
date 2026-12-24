import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/tarea.dart';
import '../../../providers/tareas_provider.dart';
import 'tarea_detalle_sheet.dart';
import 'rendir_examen_screen.dart';

final _filtroEstadoProvider = StateProvider<EstadoTarea?>((ref) => null);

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

IconData _iconoEstado(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return Icons.check_circle_outline;
    case EstadoTarea.atrasado:
      return Icons.warning_amber_rounded;
    case EstadoTarea.ausente:
      return Icons.person_off_outlined;
    case EstadoTarea.pendiente:
      return Icons.hourglass_empty_rounded;
  }
}

class TareasScreen extends ConsumerWidget {
  const TareasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tareasAsync = ref.watch(tareasProvider);
    final filtro = ref.watch(_filtroEstadoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mis Tareas')),
      body: tareasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error al cargar tareas: $e')),
        data: (data) {
          if (data.tareas.isEmpty) {
            return const Center(child: Text('No hay tareas publicadas todavía.'));
          }

          final visibles =
          filtro == null ? data.tareas : data.tareas.where((t) => t.estadoCalculado == filtro).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: _ResumenChips(resumen: data.resumen, filtro: filtro),
              ),
              const Divider(height: 1),
              Expanded(
                child: visibles.isEmpty
                    ? const Center(child: Text('No hay tareas en este estado.'))
                    : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: visibles.length,
                  itemBuilder: (context, i) => _TareaCard(tarea: visibles[i]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ResumenChips extends ConsumerWidget {
  const _ResumenChips({required this.resumen, required this.filtro});
  final ResumenTareas resumen;
  final EstadoTarea? filtro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opciones = <(String, EstadoTarea?, int, Color)>[
      ('Todas', null, resumen.total, Colors.grey),
      ('Atrasadas', EstadoTarea.atrasado, resumen.atrasados, const Color(0xFFEF4444)),
      ('Pendientes', EstadoTarea.pendiente, resumen.pendientes, const Color(0xFFF59E0B)),
      ('Entregadas', EstadoTarea.entregado, resumen.entregados, const Color(0xFF10B981)),
      if (resumen.ausentes > 0) ('Ausentes', EstadoTarea.ausente, resumen.ausentes, const Color(0xFF6B7280)),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: opciones.map((o) {
          final (label, estado, count, color) = o;
          final activo = filtro == estado;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('$label ($count)'),
              selected: activo,
              selectedColor: color.withValues(alpha: 0.18),
              side: BorderSide(color: activo ? color : Theme.of(context).dividerColor),
              labelStyle: TextStyle(
                color: activo ? color : null,
                fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
                fontSize: 12.5,
              ),
              onSelected: (_) => ref.read(_filtroEstadoProvider.notifier).state = estado,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TareaCard extends ConsumerWidget {
  const _TareaCard({required this.tarea});
  final TareaEstudiante tarea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = _colorEstado(tarea.estadoCalculado);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final actualizado = await mostrarDetalleTarea(context, tarea);
          if (actualizado == true) {
            ref.invalidate(tareasProvider);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: Icon(
                      tarea.esVirtual ? Icons.quiz_outlined : _iconoEstado(tarea.estadoCalculado),
                      color: tarea.esVirtual ? const Color(0xFF0288D1) : color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(tarea.evaluacionNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                            ),
                            if (tarea.esVirtual) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                margin: const EdgeInsets.only(right: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0288D1).withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.computer_rounded, size: 11, color: Color(0xFF0288D1)),
                                    SizedBox(width: 4),
                                    Text(
                                      'En Línea',
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF0288D1)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                              child: Text(_labelEstado(tarea.estadoCalculado), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${tarea.materiaNombre} · ${tarea.dimensionNombre}',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (tarea.fechaLimite != null) ...[
                              Icon(Icons.event_outlined, size: 13, color: Colors.grey.shade500),
                              const SizedBox(width: 4),
                              Text(_fechaLimiteLabel(tarea), style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500, fontWeight: FontWeight.w600)),
                            ],
                            if (tarea.puntajeObtenido != null) ...[
                              const Spacer(),
                              Text(
                                '${tarea.puntajeObtenido!.toStringAsFixed(1)}/${tarea.puntajeMaximo.toStringAsFixed(0)}',
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: color),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20),
                ],
              ),
              if (tarea.esVirtual && tarea.estadoCalculado != EstadoTarea.entregado) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0288D1),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RendirExamenScreen(
                            evaluacionId: tarea.evaluacionId,
                            evaluacionNombre: tarea.evaluacionNombre,
                          ),
                        ),
                      ).then((_) {
                        ref.invalidate(tareasProvider);
                      });
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Rendir Examen Virtual', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _fechaLimiteLabel(TareaEstudiante t) {
    final dias = t.diasRestantes;
    if (t.estadoCalculado == EstadoTarea.entregado) return 'Entregado';
    if (dias == null) return _fmtFecha(t.fechaLimite!);
    if (dias < 0) return 'Venció hace ${dias.abs()} día${dias.abs() == 1 ? '' : 's'}';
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