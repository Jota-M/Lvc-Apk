// screens/dashboard/docente/asistencia/asistencia_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/asistencia_docente.dart';
import '../../../../providers/asistencia_docente_provider.dart';
import '../widgets/docente_module_ui.dart';
import 'asistencia_detalle_screen.dart';

const _diasSemana = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];
const _meses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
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
    final p = SelectorHijosPalette.of(context);
    final fecha = ref.watch(fechaAsistenciaProvider);
    final soloDelDia = ref.watch(soloDelDiaAsistenciaProvider);
    final asignacionesAsync = ref.watch(misAsignacionesProvider(fecha));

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
        ref.read(fechaAsistenciaProvider.notifier).state =
            elegida.toIso8601String().substring(0, 10);
      }
    }

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Asistencia',
                subtitulo: 'Control diario por materia',
                trailingIcon: Icons.fact_check_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async =>
                      ref.invalidate(misAsignacionesProvider(fecha)),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      _SelectorFecha(fecha: fecha, onTap: elegirFecha),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            PadreFilterPill(
                              label: 'Clases del día',
                              icon: Icons.today_rounded,
                              selected: soloDelDia,
                              onTap: () => ref
                                  .read(soloDelDiaAsistenciaProvider.notifier)
                                  .state = true,
                            ),
                            const SizedBox(width: 8),
                            PadreFilterPill(
                              label: 'Todas',
                              icon: Icons.view_list_rounded,
                              selected: !soloDelDia,
                              onTap: () => ref
                                  .read(soloDelDiaAsistenciaProvider.notifier)
                                  .state = false,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      asignacionesAsync.when(
                        loading: () => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: CircularProgressIndicator(color: p.accent),
                          ),
                        ),
                        error: (e, _) => SelectorHijosStateCard(
                          icon: Icons.cloud_off_rounded,
                          mensaje: 'No se pudo cargar tus materias.\n$e',
                          onRetry: () =>
                              ref.invalidate(misAsignacionesProvider(fecha)),
                        ),
                        data: (asignaciones) {
                          if (asignaciones.isEmpty) {
                            if (soloDelDia) {
                              final accentText =
                                  p.isDark ? p.accent : p.accentDark;
                              return DocenteSurfaceCard(
                                margin: const EdgeInsets.only(top: 12),
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.event_busy_outlined,
                                      size: 40,
                                      color: p.accent,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No tenés clases programadas para esta fecha',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                        color: p.titleColor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton.icon(
                                      onPressed: () => ref
                                          .read(
                                            soloDelDiaAsistenciaProvider
                                                .notifier,
                                          )
                                          .state = false,
                                      icon: Icon(
                                        Icons.view_list_rounded,
                                        size: 18,
                                        color: accentText,
                                      ),
                                      label: Text(
                                        'Ver todas mis materias',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: accentText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                            return const SelectorHijosStateCard(
                              icon: Icons.event_note_rounded,
                              mensaje:
                                  'No tenés asignaciones activas para este período académico. Contactá al administrador si esto es un error.',
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DocenteSectionHeader(
                                icon: Icons.fact_check_rounded,
                                titulo: 'Asignaciones',
                                countLabel: '${asignaciones.length}',
                              ),
                              const SizedBox(height: 12),
                              ...asignaciones.map(
                                (a) => _AsignacionCard(
                                  asignacion: a,
                                  fecha: fecha,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectorFecha extends StatelessWidget {
  const _SelectorFecha({required this.fecha, required this.onTap});
  final String fecha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final esHoy = fecha == DateTime.now().toIso8601String().substring(0, 10);

    return DocenteSurfaceCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          const DocenteIconBox(
            icon: Icons.calendar_today_rounded,
            size: 38,
            iconSize: 18,
            borderRadius: 11,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _formatearFecha(fecha),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: p.titleColor,
              ),
            ),
          ),
          if (esHoy) ...[
            const SizedBox(width: 8),
            const DocenteBadgePill(label: 'HOY'),
          ],
          const SizedBox(width: 8),
          Icon(
            Icons.edit_calendar_outlined,
            size: 19,
            color: accentText,
          ),
        ],
      ),
    );
  }
}

class _AsignacionCard extends StatelessWidget {
  const _AsignacionCard({required this.asignacion, required this.fecha});
  final AsignacionDocente asignacion;
  final String fecha;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final completada = asignacion.asistenciaCompleta;
    final pct = asignacion.porcentajeMarcado.round();
    const verde = Color(0xFF10B981);

    return DocenteSurfaceCard(
      highlighted: completada,
      accentOverride: completada ? verde : null,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              AsistenciaDetalleScreen(asignacion: asignacion, fecha: fecha),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DocenteIconBox(
                icon: Icons.school_rounded,
                color: completada ? verde : null,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asignacion.materiaNombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: p.titleColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${asignacion.gradoNombre} "${asignacion.paraleloNombre}" · ${asignacion.turnoNombre}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.subtitleColor,
                      ),
                    ),
                    if (asignacion.horariosDia != null &&
                        asignacion.horariosDia!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 12.5,
                            color: accentText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              asignacion.horariosDia!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.2,
                                fontWeight: FontWeight.w700,
                                color: accentText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _EstadoChip(
                completada: completada,
                sinClaseHoy: asignacion.tieneClaseHoy == false,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : p.accent.withValues(alpha: 0.10),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _ContadorPill(
                      label: 'P',
                      valor: asignacion.presentes,
                      color: verde,
                    ),
                    _ContadorPill(
                      label: 'A',
                      valor: asignacion.ausentes,
                      color: const Color(0xFFEF4444),
                    ),
                    _ContadorPill(
                      label: 'T',
                      valor: asignacion.tardanzas,
                      color: const Color(0xFFF59E0B),
                    ),
                    _ContadorPill(
                      label: 'J',
                      valor: asignacion.justificados,
                      color: const Color(0xFF3B82F6),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${asignacion.totalMarcados} / ${asignacion.totalEstudiantes} marcados',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.subtitleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 5,
              backgroundColor: p.isDark
                  ? Colors.white.withValues(alpha: 0.09)
                  : p.accent.withValues(alpha: 0.10),
              valueColor: AlwaysStoppedAnimation(
                completada ? verde : p.accent,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                completada ? 'Ver detalle' : 'Pasar lista',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: completada
                      ? (p.isDark
                          ? Color.lerp(verde, Colors.white, 0.25)!
                          : const Color(0xFF047857))
                      : accentText,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: completada
                    ? (p.isDark
                        ? Color.lerp(verde, Colors.white, 0.25)!
                        : const Color(0xFF047857))
                    : accentText,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EstadoChip extends StatelessWidget {
  const _EstadoChip({
    required this.completada,
    this.sinClaseHoy = false,
  });
  final bool completada;
  final bool sinClaseHoy;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    const verde = Color(0xFF10B981);
    const ambar = Color(0xFFD97706);

    final color = completada ? verde : (sinClaseHoy ? ambar : p.accent);
    final icono = completada
        ? Icons.check_circle_rounded
        : (sinClaseHoy
            ? Icons.calendar_today_outlined
            : Icons.radio_button_unchecked_rounded);
    final texto = completada
        ? 'Lista pasada'
        : (sinClaseHoy ? 'Sin clase' : 'Pendiente');

    return DocenteBadgePill(
      label: texto,
      icon: icono,
      color: (completada || sinClaseHoy) ? color : null,
    );
  }
}

class _ContadorPill extends StatelessWidget {
  const _ContadorPill({
    required this.label,
    required this.valor,
    required this.color,
  });
  final String label;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final fg = p.isDark
        ? Color.lerp(color, Colors.white, 0.24)!
        : Color.lerp(color, Colors.black, 0.14)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: p.isDark ? 0.28 : 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$valor',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: fg,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: fg.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }
}
