// lib/screens/dashboard/docente/widgets/proxima_clase_card.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/horario_docente.dart';
import '../../../../providers/horario_docente_provider.dart';
import '../../../../utils/date_utils.dart';
import '../horario/horario_screen.dart';

String _horaFormateada(String hhmmss) {
  if (hhmmss.length >= 5) return hhmmss.substring(0, 5);
  return hhmmss;
}

DateTime? _toDateTime(DateTime base, String hhmmss) {
  try {
    final parts = hhmmss.split(':');
    if (parts.length < 2) return null;
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    return DateTime(base.year, base.month, base.day, h, m);
  } catch (_) {
    return null;
  }
}

class ProximaClaseCard extends ConsumerWidget {
  const ProximaClaseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final horarioAsync = ref.watch(horarioDocenteProvider);

    return horarioAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (resumen) {
        if (resumen.celdas.isEmpty) {
          return const SizedBox.shrink();
        }

        final now = DateUtilsBolivia.now();
        final diaHoy = now.weekday; // 1 = Lunes .. 7 = Domingo

        // Celdas de hoy ordenadas por hora de inicio
        final celdasHoy = resumen.celdas
            .where((c) => c.diaSemana == diaHoy)
            .toList()
          ..sort((a, b) => a.horaInicio.compareTo(b.horaInicio));

        CeldaHorario? claseEnCurso;
        CeldaHorario? siguienteClaseHoy;
        CeldaHorario? proximaDespuesDeEnCurso;

        for (final celda in celdasHoy) {
          final inicio = _toDateTime(now, celda.horaInicio);
          final fin = _toDateTime(now, celda.horaFin);
          if (inicio == null || fin == null) continue;

          if (now.isAfter(inicio) && now.isBefore(fin) ||
              now.isAtSameMomentAs(inicio)) {
            claseEnCurso = celda;
          } else if (inicio.isAfter(now)) {
            if (claseEnCurso != null) {
              proximaDespuesDeEnCurso ??= celda;
            }
            siguienteClaseHoy ??= celda;
          }
        }

        // Si hoy hay clase en curso
        if (claseEnCurso != null) {
          return _TarjetaClase(
            tipo: _TipoEstadoClase.enCurso,
            celda: claseEnCurso,
            siguienteCelda: proximaDespuesDeEnCurso,
            isDark: isDark,
          );
        }

        // Si hoy viene una clase más tarde
        if (siguienteClaseHoy != null) {
          return _TarjetaClase(
            tipo: _TipoEstadoClase.proximaHoy,
            celda: siguienteClaseHoy,
            isDark: isDark,
          );
        }

        // Si hoy hubo clases pero ya concluyeron
        if (celdasHoy.isNotEmpty) {
          return _TarjetaJornadaFinalizada(
            totalClases: celdasHoy.length,
            isDark: isDark,
          );
        }

        // Si hoy no tiene clases (fin de semana o día sin asignación)
        // Buscar la próxima clase en los días siguientes
        CeldaHorario? proximaEnSemana;
        for (int offset = 1; offset <= 7; offset++) {
          final targetDia = ((diaHoy - 1 + offset) % 7) + 1;
          final celdasDia = resumen.celdas
              .where((c) => c.diaSemana == targetDia)
              .toList()
            ..sort((a, b) => a.horaInicio.compareTo(b.horaInicio));
          if (celdasDia.isNotEmpty) {
            proximaEnSemana = celdasDia.first;
            break;
          }
        }

        return _TarjetaSinClasesHoy(
          proximaCelda: proximaEnSemana,
          isDark: isDark,
        );
      },
    );
  }
}

enum _TipoEstadoClase { enCurso, proximaHoy }

class _TarjetaClase extends StatelessWidget {
  const _TarjetaClase({
    required this.tipo,
    required this.celda,
    this.siguienteCelda,
    required this.isDark,
  });

  final _TipoEstadoClase tipo;
  final CeldaHorario celda;
  final CeldaHorario? siguienteCelda;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final esEnCurso = tipo == _TipoEstadoClase.enCurso;

    final colorPrimario = esEnCurso
        ? const Color(0xFF10B981) // Verde esmeralda vivo
        : (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1));

    final horaInicio = _horaFormateada(celda.horaInicio);
    final horaFin = _horaFormateada(celda.horaFin);

    // Cálculo de tiempo restante si es próxima hoy
    String? tiempoRestanteTexto;
    if (!esEnCurso) {
      final now = DateUtilsBolivia.now();
      final inicio = _toDateTime(now, celda.horaInicio);
      if (inicio != null) {
        final diff = inicio.difference(now);
        if (diff.inMinutes > 0 && diff.inMinutes < 60) {
          tiempoRestanteTexto = 'Inicia en ${diff.inMinutes} min';
        } else if (diff.inMinutes >= 60) {
          final horas = diff.inHours;
          final mins = diff.inMinutes % 60;
          tiempoRestanteTexto = 'Inicia en ${horas}h ${mins > 0 ? '$mins min' : ''}';
        }
      }
    } else {
      final now = DateUtilsBolivia.now();
      final fin = _toDateTime(now, celda.horaFin);
      if (fin != null) {
        final diff = fin.difference(now);
        if (diff.inMinutes > 0) {
          tiempoRestanteTexto = 'Termina en ${diff.inMinutes} min';
        }
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: isDark
            ? colorPrimario.withValues(alpha: 0.08)
            : colorPrimario.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorPrimario.withValues(alpha: isDark ? 0.35 : 0.28),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: colorPrimario.withValues(alpha: isDark ? 0.2 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HorarioScreen()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fila superior: Badge de Estado + Tiempo + Botón ver horario
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4.5),
                      decoration: BoxDecoration(
                        color: colorPrimario.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colorPrimario.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (esEnCurso) ...[
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: colorPrimario,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            esEnCurso ? 'EN CURSO AHORA' : 'SIGUIENTE CLASE HOY',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: colorPrimario,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (tiempoRestanteTexto != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.timer_outlined,
                                size: 12,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.65)),
                            const SizedBox(width: 4),
                            Text(
                              tiempoRestanteTexto,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Materia + Grado y Paralelo
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colorPrimario.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        esEnCurso
                            ? Icons.play_circle_fill_rounded
                            : Icons.schedule_rounded,
                        color: colorPrimario,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            celda.materiaNombre,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16.5,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              if (celda.cursoNombre.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: colorPrimario.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    celda.cursoNombre,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: colorPrimario,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                celda.bloqueNombre,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Datos de hora y aula
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.25)
                        : Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.access_time_rounded,
                          size: 15, color: colorPrimario),
                      const SizedBox(width: 6),
                      Text(
                        '$horaInicio - $horaFin',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      if (celda.aula != null && celda.aula!.isNotEmpty) ...[
                        Icon(Icons.meeting_room_outlined,
                            size: 15,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6)),
                        const SizedBox(width: 5),
                        Text(
                          celda.aula!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Icon(Icons.chevron_right_rounded,
                          size: 18, color: colorPrimario),
                    ],
                  ),
                ),

                // Nota sobre siguiente clase si la actual está en curso
                if (siguienteCelda != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.arrow_forward_rounded,
                          size: 12,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5)),
                      const SizedBox(width: 5),
                      Text(
                        'A continuación: ${siguienteCelda!.materiaNombre} (${_horaFormateada(siguienteCelda!.horaInicio)})',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaJornadaFinalizada extends StatelessWidget {
  const _TarjetaJornadaFinalizada({
    required this.totalClases,
    required this.isDark,
  });

  final int totalClases;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const verde = Color(0xFF10B981);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HorarioScreen()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: verde.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      color: verde, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '¡Jornada de clases completada!',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Concluiste tus $totalClases periodos de hoy. Consulta tu horario semanal.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaSinClasesHoy extends StatelessWidget {
  const _TarjetaSinClasesHoy({
    this.proximaCelda,
    required this.isDark,
  });

  final CeldaHorario? proximaCelda;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HorarioScreen()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.wb_sunny_rounded, color: accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sin clases programadas para hoy',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        proximaCelda != null
                            ? 'Próxima: ${proximaCelda!.nombreDia} a las ${_horaFormateada(proximaCelda!.horaInicio)} · ${proximaCelda!.materiaNombre}'
                            : 'Toca aquí para revisar tu horario semanal completo.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
