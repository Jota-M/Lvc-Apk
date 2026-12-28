import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/horario.dart';
import '../../../providers/horario_provider.dart';
import 'widgets/estudiante_module_ui.dart';

/// Día de la semana seleccionado en la vista de Horario.
/// Se inicializa en null; la screen lo setea al día actual (o al primero
/// disponible) apenas llega la respuesta.
final _diaSeleccionadoProvider = StateProvider<int?>((ref) => null);

class HorarioScreen extends ConsumerWidget {
  const HorarioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final horarioAsync = ref.watch(horarioProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Mi Horario',
                subtitulo: 'Clases y periodos semanales',
                actions: [
                  IconButton(
                    icon: Icon(Icons.refresh_rounded, color: accentText),
                    tooltip: 'Actualizar horario',
                    onPressed: () => ref.invalidate(horarioProvider),
                  ),
                ],
              ),
              Expanded(
                child: horarioAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => RefreshIndicator(
                    color: p.accent,
                    onRefresh: () async => ref.invalidate(horarioProvider),
                    child: EstudiantePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudo cargar el horario.\n$e',
                      onRetry: () => ref.invalidate(horarioProvider),
                    ),
                  ),
                  data: (horario) {
                    if (horario == null || horario.grilla.isEmpty) {
                      return RefreshIndicator(
                        color: p.accent,
                        onRefresh: () async => ref.invalidate(horarioProvider),
                        child: const EstudiantePullToRefreshState(
                          icon: Icons.event_busy_rounded,
                          mensaje:
                              'El horario de tu curso todavía no fue publicado.',
                        ),
                      );
                    }
                    return _HorarioBody(horario: horario);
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

class _HorarioBody extends ConsumerWidget {
  const _HorarioBody({required this.horario});
  final HorarioEstudiante horario;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final diaSeleccionado = ref.watch(_diaSeleccionadoProvider);
    final hoy = DateTime.now().weekday; // 1=Lunes ... 7=Domingo

    if (diaSeleccionado == null) {
      final diaInicial = horario.grilla.any((d) => d.diaNumero == hoy)
          ? hoy
          : horario.grilla.first.diaNumero;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(_diaSeleccionadoProvider.notifier).state = diaInicial;
      });
    }

    final diaActual = horario.grilla.firstWhere(
      (d) => d.diaNumero == diaSeleccionado,
      orElse: () => horario.grilla.first,
    );
    final bloquesOrdenados = [...diaActual.bloques]
      ..sort((a, b) => a.bloqueNumero.compareTo(b.bloqueNumero));

    final totalClasesSemanal = horario.grilla.fold<int>(
      0,
      (sum, d) => sum + d.bloques.where((b) => !b.esRecreo).length,
    );

    return Column(
      children: [
        // ── Chips resumen ───────────────────────────────────
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            children: [
              EstudianteBadgePill(
                label:
                    '$totalClasesSemanal ${totalClasesSemanal == 1 ? 'clase' : 'clases'}/sem',
                icon: Icons.schedule_rounded,
              ),
              const SizedBox(width: 8),
              EstudianteBadgePill(
                label:
                    '${horario.grilla.length} ${horario.grilla.length == 1 ? 'día' : 'días'}',
                icon: Icons.date_range_rounded,
              ),
            ],
          ),
        ),

        // ── Selector de días ────────────────────────────────
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            itemCount: horario.grilla.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final d = horario.grilla[i];
              final activo = d.diaNumero == (diaSeleccionado ?? diaActual.diaNumero);
              final esHoy = d.diaNumero == hoy;
              final etiqueta =
                  esHoy ? '${_diaCorto(d.diaNombre)} · Hoy' : _diaCorto(d.diaNombre);
              return PadreFilterPill(
                label: etiqueta,
                selected: activo,
                onTap: () => ref.read(_diaSeleccionadoProvider.notifier).state =
                    d.diaNumero,
              );
            },
          ),
        ),

        // ── Lista de bloques ────────────────────────────────
        Expanded(
          child: RefreshIndicator(
            color: p.accent,
            onRefresh: () async => ref.invalidate(horarioProvider),
            child: bloquesOrdenados.isEmpty
                ? const EstudiantePullToRefreshState(
                    icon: Icons.weekend_outlined,
                    mensaje: 'No tenés clases este día.',
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    itemCount: bloquesOrdenados.length,
                    itemBuilder: (context, i) =>
                        _BloqueCard(bloque: bloquesOrdenados[i]),
                  ),
          ),
        ),
      ],
    );
  }

  String _diaCorto(String nombre) {
    if (nombre.length <= 4) return nombre;
    return nombre.substring(0, 3);
  }
}

class _BloqueCard extends StatelessWidget {
  const _BloqueCard({required this.bloque});
  final BloqueHorario bloque;

  Color _colorMateria(Color fallback) {
    if (bloque.esRecreo) return const Color(0xFF9CA3AF);
    if (bloque.materiaColor != null) {
      try {
        final hex = bloque.materiaColor!.replaceFirst('#', '');
        return Color(int.parse('FF$hex', radix: 16));
      } catch (_) {
        // color inválido, seguimos con el fallback
      }
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorMateria(p.accent);

    if (bloque.esRecreo) {
      return EstudianteSurfaceCard(
        highlighted: true,
        accentOverride: const Color(0xFF9CA3AF),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        margin: const EdgeInsets.only(bottom: 10),
        borderRadius: 14,
        child: Row(
          children: [
            const EstudianteIconBox(
              icon: Icons.free_breakfast_rounded,
              color: Color(0xFF9CA3AF),
              size: 34,
              iconSize: 18,
              borderRadius: 10,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${_fmt(bloque.horaInicio)} – ${_fmt(bloque.horaFin)} · ${bloque.bloqueNombre}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.subtitleColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: p.isDark
              ? Colors.white.withValues(alpha: 0.12)
              : color.withValues(alpha: 0.16),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.32)
                : color.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 5,
              child: ColoredBox(color: color),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EstudianteBadgePill(
                    label:
                        '${_fmt(bloque.horaInicio)} – ${_fmt(bloque.horaFin)}',
                    icon: Icons.schedule_rounded,
                    color: color,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    bloque.materiaNombre ?? bloque.bloqueNombre,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                      color: p.titleColor,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (bloque.docenteNombreCompleto.isNotEmpty ||
                      bloque.aula != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        if (bloque.docenteNombreCompleto.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
                                size: 14,
                                color: p.subtitleColor,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  bloque.docenteNombreCompleto,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    color: p.subtitleColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (bloque.aula != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.room_outlined,
                                size: 14,
                                color: p.subtitleColor,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  bloque.aula!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    color: p.subtitleColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(String hora) => hora.length >= 5 ? hora.substring(0, 5) : hora;
}
