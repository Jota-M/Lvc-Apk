// screens/dashboard/docente/asistencia/asistencia_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/asistencia_docente.dart';
import '../../../../providers/asistencia_docente_provider.dart';
import 'asistencia_detalle_screen.dart';

const _diasSemana = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

String _formatearFecha(String isoFecha) {
  final d = DateTime.parse(isoFecha);
  final dia = _diasSemana[d.weekday - 1];
  final mes = _meses[d.month - 1];
  return '${dia[0].toUpperCase()}${dia.substring(1)} ${d.day} de $mes de ${d.year}';
}

class AsistenciaScreen extends ConsumerWidget {
  const AsistenciaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fecha = ref.watch(fechaAsistenciaProvider);
    final soloDelDia = ref.watch(soloDelDiaAsistenciaProvider);
    final asignacionesAsync = ref.watch(misAsignacionesProvider(fecha));
    final theme = Theme.of(context);
    final gradient = LinearGradient(colors: [theme.colorScheme.primary, theme.colorScheme.secondary]);

    Future<void> elegirFecha() async {
      final hoy = DateTime.now();
      final elegida = await showDatePicker(
        context: context,
        initialDate: DateTime.tryParse(fecha) ?? hoy,
        firstDate: DateTime(hoy.year - 1),
        lastDate: hoy,
        locale: const Locale('es', 'BO'),
      );
      if (elegida != null) {
        ref.read(fechaAsistenciaProvider.notifier).state = elegida.toIso8601String().substring(0, 10);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Control de Asistencia')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misAsignacionesProvider(fecha)),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SelectorFecha(fecha: fecha, gradient: gradient, onTap: elegirFecha),
            const SizedBox(height: 12),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Clases del día'),
                  selected: soloDelDia,
                  onSelected: (_) =>
                      ref.read(soloDelDiaAsistenciaProvider.notifier).state = true,
                  selectedColor: theme.colorScheme.primary.withValues(alpha: 0.16),
                  side: BorderSide(
                    color: soloDelDia
                        ? theme.colorScheme.primary
                        : theme.dividerColor.withValues(alpha: 0.4),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: soloDelDia ? FontWeight.w800 : FontWeight.w600,
                    color: soloDelDia ? theme.colorScheme.primary : null,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Todas'),
                  selected: !soloDelDia,
                  onSelected: (_) =>
                      ref.read(soloDelDiaAsistenciaProvider.notifier).state = false,
                  selectedColor: theme.colorScheme.primary.withValues(alpha: 0.16),
                  side: BorderSide(
                    color: !soloDelDia
                        ? theme.colorScheme.primary
                        : theme.dividerColor.withValues(alpha: 0.4),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: !soloDelDia ? FontWeight.w800 : FontWeight.w600,
                    color: !soloDelDia ? theme.colorScheme.primary : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            asignacionesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text('No se pudo cargar tus materias: $e'),
              ),
              data: (asignaciones) {
                if (asignaciones.isEmpty) {
                  if (soloDelDia) {
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_busy_outlined,
                            size: 36,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'No tenés clases programadas para esta fecha',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () => ref
                                .read(soloDelDiaAsistenciaProvider.notifier)
                                .state = false,
                            child: const Text('Ver todas mis materias'),
                          ),
                        ],
                      ),
                    );
                  }
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'No tenés asignaciones activas para este período académico. '
                      'Contactá al administrador si esto es un error.',
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: asignaciones
                      .map((a) => _AsignacionCard(
                            asignacion: a,
                            fecha: fecha,
                            gradient: gradient,
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectorFecha extends StatelessWidget {
  const _SelectorFecha({required this.fecha, required this.gradient, required this.onTap});
  final String fecha;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final esHoy = fecha == DateTime.now().toIso8601String().substring(0, 10);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _formatearFecha(fecha),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
            if (esHoy)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'HOY',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: theme.colorScheme.primary),
                ),
              ),
            const SizedBox(width: 6),
            Icon(Icons.edit_calendar_outlined, size: 18, color: theme.colorScheme.primary),
          ],
        ),
      ),
    );
  }
}

class _AsignacionCard extends StatelessWidget {
  const _AsignacionCard({required this.asignacion, required this.fecha, required this.gradient});
  final AsignacionDocente asignacion;
  final String fecha;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completada = asignacion.asistenciaCompleta;
    final pct = asignacion.porcentajeMarcado.round();
    const verde = Color(0xFF10B981);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(9)),
                child: const Icon(Icons.school_rounded, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(asignacion.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    Text(
                      '${asignacion.gradoNombre} "${asignacion.paraleloNombre}" · ${asignacion.turnoNombre}',
                      style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                    ),
                    if (asignacion.horariosDia != null &&
                        asignacion.horariosDia!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 12,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              asignacion.horariosDia!,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AsistenciaDetalleScreen(asignacion: asignacion, fecha: fecha),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: completada ? verde.withValues(alpha: 0.4) : theme.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _EstadoChip(
                        completada: completada,
                        sinClaseHoy: asignacion.tieneClaseHoy == false,
                        gradient: gradient,
                      ),
                      Text('${asignacion.totalMarcados} / ${asignacion.totalEstudiantes} marcados',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _ContadorPill(label: 'P', valor: asignacion.presentes, color: verde),
                      _ContadorPill(label: 'A', valor: asignacion.ausentes, color: const Color(0xFFEF4444)),
                      _ContadorPill(label: 'T', valor: asignacion.tardanzas, color: const Color(0xFFF59E0B)),
                      _ContadorPill(label: 'J', valor: asignacion.justificados, color: const Color(0xFF3B82F6)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct / 100,
                      minHeight: 5,
                      backgroundColor: theme.dividerColor.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation(completada ? verde : theme.colorScheme.primary),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        completada ? 'Ver detalle' : 'Pasar lista',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.colorScheme.primary),
                      ),
                      Icon(Icons.chevron_right, size: 18, color: theme.colorScheme.primary),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstadoChip extends StatelessWidget {
  const _EstadoChip({
    required this.completada,
    required this.gradient,
    this.sinClaseHoy = false,
  });
  final bool completada;
  final bool sinClaseHoy;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    const verde = Color(0xFF10B981);
    const ambar = Color(0xFFD97706);
    final theme = Theme.of(context);
    final color = completada
        ? verde
        : sinClaseHoy
            ? ambar
            : theme.colorScheme.primary;
    final icono = completada
        ? Icons.check_circle
        : sinClaseHoy
            ? Icons.calendar_today_outlined
            : Icons.radio_button_unchecked;
    final texto = completada
        ? 'Lista pasada'
        : sinClaseHoy
            ? 'Sin clase hoy'
            : 'Pendiente';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _ContadorPill extends StatelessWidget {
  const _ContadorPill({required this.label, required this.valor, required this.color});
  final String label;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$valor', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(width: 3),
          Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color.withValues(alpha: 0.7))),
        ],
      ),
    );
  }
}
