// screens/dashboard/docente/horario/horario_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/horario_docente.dart';
import '../../../../providers/horario_docente_provider.dart';
import '../../../../utils/date_utils.dart';
import '../widgets/docente_module_ui.dart';

String _horaFormato(String hhmmss) {
  if (hhmmss.length >= 5) return hhmmss.substring(0, 5);
  return hhmmss;
}

Color _colorMateria(String? hex, Color fallback) {
  if (hex == null || hex.isEmpty) return fallback;
  final limpio = hex.replaceAll('#', '');
  final valor = int.tryParse(
    limpio.length == 6 ? 'FF$limpio' : limpio,
    radix: 16,
  );
  return valor != null ? Color(valor) : fallback;
}

DateTime? _toTimeToday(DateTime base, String hhmmss) {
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

class HorarioScreen extends ConsumerStatefulWidget {
  const HorarioScreen({super.key});

  @override
  ConsumerState<HorarioScreen> createState() => _HorarioScreenState();
}

class _HorarioScreenState extends ConsumerState<HorarioScreen>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  int _diasCount = 0;

  void _initTabController(List<int> dias) {
    if (_tabController != null && _diasCount == dias.length) return;
    _tabController?.dispose();
    _diasCount = dias.length;

    final diaHoy = DateUtilsBolivia.now().weekday;
    final initialIndex = dias.indexOf(diaHoy);

    _tabController = TabController(
      length: dias.length,
      vsync: this,
      initialIndex: initialIndex != -1 ? initialIndex : 0,
    );
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final horarioAsync = ref.watch(horarioDocenteProvider);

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
                    onPressed: () => ref.invalidate(horarioDocenteProvider),
                  ),
                ],
              ),
              Expanded(
                child: horarioAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (err, _) => RefreshIndicator(
                    color: p.accent,
                    onRefresh: () async =>
                        ref.invalidate(horarioDocenteProvider),
                    child: DocentePullToRefreshState(
                      icon: Icons.calendar_today_outlined,
                      mensaje: err.toString().contains('404')
                          ? 'Todavía no hay un horario publicado para este período.'
                          : 'No se pudo cargar tu horario.\n$err',
                      onRetry: () => ref.invalidate(horarioDocenteProvider),
                    ),
                  ),
                  data: (resumen) {
                    final dias = resumen.diasConClases;

                    if (dias.isEmpty || resumen.celdas.isEmpty) {
                      return RefreshIndicator(
                        color: p.accent,
                        onRefresh: () async =>
                            ref.invalidate(horarioDocenteProvider),
                        child: const DocentePullToRefreshState(
                          icon: Icons.event_busy_rounded,
                          mensaje:
                              'Todavía no se ha publicado el horario escolar para el período actual.',
                        ),
                      );
                    }

                    _initTabController(dias);
                    final diaHoy = DateUtilsBolivia.now().weekday;

                    // Extraer materias asignadas únicas con sus cursos
                    final materiasUnicas = <String>{
                      for (final c in resumen.celdas) c.materiaNombre,
                    };

                    return Column(
                      children: [
                        // ── Chips resumen ───────────────────────────────────
                        SizedBox(
                          height: 44,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            children: [
                              DocenteBadgePill(
                                label:
                                    '${resumen.totalHoras} Periodos/sem',
                                icon: Icons.schedule_rounded,
                              ),
                              const SizedBox(width: 8),
                              DocenteBadgePill(
                                label: '${materiasUnicas.length} Materias',
                                icon: Icons.menu_book_rounded,
                              ),
                              const SizedBox(width: 8),
                              DocenteBadgePill(
                                label: '${dias.length} Días',
                                icon: Icons.date_range_rounded,
                              ),
                            ],
                          ),
                        ),

                        // ── Tabs de días en contenedor pill ────────────────
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                          child: _DiasSegmentedTabs(
                            controller: _tabController!,
                            dias: dias,
                            diaHoy: diaHoy,
                            resumen: resumen,
                          ),
                        ),

                        // ── Lista de clases por día ────────────────────────
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: dias.map((dia) {
                              return _DiaTabContent(
                                dia: dia,
                                resumen: resumen,
                                onRefresh: () async =>
                                    ref.invalidate(horarioDocenteProvider),
                              );
                            }).toList(),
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

class _DiasSegmentedTabs extends StatelessWidget {
  const _DiasSegmentedTabs({
    required this.controller,
    required this.dias,
    required this.diaHoy,
    required this.resumen,
  });

  final TabController controller;
  final List<int> dias;
  final int diaHoy;
  final HorarioDocenteResumen resumen;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final selectedFg = p.isDark ? Colors.black : Colors.white;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: p.accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : p.accent.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return TabBar(
            controller: controller,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            splashBorderRadius: BorderRadius.circular(12),
            indicator: BoxDecoration(
              color: p.accent,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: p.accent.withValues(alpha: p.isDark ? 0.25 : 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            labelColor: selectedFg,
            unselectedLabelColor: p.subtitleColor,
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.1,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            tabs: List.generate(dias.length, (index) {
              final d = dias[index];
              final esHoy = d == diaHoy;
              final seleccionado = controller.index == index;
              final celdasCount =
                  resumen.celdas.where((c) => c.diaSemana == d).length;

              final badgeBg = seleccionado
                  ? selectedFg.withValues(alpha: 0.18)
                  : (esHoy
                      ? p.accent.withValues(alpha: p.isDark ? 0.20 : 0.14)
                      : (p.isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : p.accent.withValues(alpha: 0.08)));
              final badgeFg = seleccionado
                  ? selectedFg
                  : (esHoy
                      ? (p.isDark ? p.accent : p.accentDark)
                      : p.subtitleColor);

              return Tab(
                height: 38,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(diasSemana[d] ?? 'Día $d'),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          esHoy ? 'HOY' : '$celdasCount',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class _DiaTabContent extends StatelessWidget {
  const _DiaTabContent({
    required this.dia,
    required this.resumen,
    required this.onRefresh,
  });

  final int dia;
  final HorarioDocenteResumen resumen;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final celdasDelDia = resumen.celdas.where((c) => c.diaSemana == dia).toList()
      ..sort((a, b) => a.horaInicio.compareTo(b.horaInicio));

    final now = DateUtilsBolivia.now();
    final esHoy = dia == now.weekday;

    return RefreshIndicator(
      color: p.accent,
      onRefresh: onRefresh,
      child: celdasDelDia.isEmpty
          ? const DocentePullToRefreshState(
              icon: Icons.weekend_rounded,
              mensaje: 'Sin clases programadas este día.',
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              itemCount: celdasDelDia.length,
              itemBuilder: (context, index) {
                final celda = celdasDelDia[index];
                final inicio = _toTimeToday(now, celda.horaInicio);
                final fin = _toTimeToday(now, celda.horaFin);

                final esEnCurso = esHoy &&
                    inicio != null &&
                    fin != null &&
                    (now.isAfter(inicio) && now.isBefore(fin) ||
                        now.isAtSameMomentAs(inicio));

                return _CeldaClaseCard(
                  celda: celda,
                  esEnCurso: esEnCurso,
                );
              },
            ),
    );
  }
}

class _CeldaClaseCard extends StatelessWidget {
  const _CeldaClaseCard({
    required this.celda,
    required this.esEnCurso,
  });

  final CeldaHorario celda;
  final bool esEnCurso;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    const verde = Color(0xFF10B981);
    final colorMateria = _colorMateria(celda.materiaColor, p.accent);
    final timeAccent = esEnCurso ? verde : colorMateria;
    final timeTextColor = p.isDark
        ? Color.lerp(timeAccent, Colors.white, 0.25)!
        : Color.lerp(timeAccent, Colors.black, 0.16)!;
    final horaInicio = _horaFormato(celda.horaInicio);
    final horaFin = _horaFormato(celda.horaFin);

    return DocenteSurfaceCard(
      highlighted: esEnCurso,
      accentOverride: esEnCurso ? verde : null,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Columna de Horario
          Container(
            width: 72,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            decoration: BoxDecoration(
              color: timeAccent.withValues(alpha: p.isDark ? 0.15 : 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: timeAccent.withValues(alpha: p.isDark ? 0.30 : 0.22),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  horaInicio,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: timeTextColor,
                  ),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  width: 14,
                  height: 1.5,
                  color: timeAccent.withValues(alpha: 0.45),
                ),
                Text(
                  horaFin,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: p.subtitleColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Columna Principal: Materia + Curso + Bloque + Aula
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        celda.materiaNombre,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: p.titleColor,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (esEnCurso) ...[
                      const SizedBox(width: 6),
                      const DocenteBadgePill(
                        label: 'EN CURSO',
                        icon: Icons.fiber_manual_record_rounded,
                        color: verde,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),

                // Cursos asignados y Bloque
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    if (celda.cursoNombre.isNotEmpty)
                      DocenteBadgePill(
                        label: celda.cursoNombre,
                        color: colorMateria,
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: p.isDark
                            ? Colors.white.withValues(alpha: 0.07)
                            : const Color(0xFFF0F5FA),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        celda.bloqueNombre,
                        style: TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w600,
                          color: p.subtitleColor,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((celda.aula != null && celda.aula!.isNotEmpty) ||
                    (celda.etiquetaPersonalizada != null &&
                        celda.etiquetaPersonalizada!.isNotEmpty)) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (celda.aula != null && celda.aula!.isNotEmpty) ...[
                        Icon(
                          Icons.meeting_room_outlined,
                          size: 14,
                          color: p.subtitleColor,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            celda.aula!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w600,
                              color: p.subtitleColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (celda.etiquetaPersonalizada != null &&
                          celda.etiquetaPersonalizada!.isNotEmpty) ...[
                        Icon(
                          Icons.label_outline_rounded,
                          size: 13.5,
                          color: p.subtitleColor,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            celda.etiquetaPersonalizada!,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontStyle: FontStyle.italic,
                              color: p.subtitleColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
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
