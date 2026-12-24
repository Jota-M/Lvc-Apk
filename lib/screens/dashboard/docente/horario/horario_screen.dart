// screens/dashboard/docente/horario/horario_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/horario_docente.dart';
import '../../../../providers/horario_docente_provider.dart';
import '../../../../utils/date_utils.dart';

String _horaFormato(String hhmmss) {
  if (hhmmss.length >= 5) return hhmmss.substring(0, 5);
  return hhmmss;
}

Color _colorMateria(String? hex, Color fallback) {
  if (hex == null || hex.isEmpty) return fallback;
  final limpio = hex.replaceAll('#', '');
  final valor = int.tryParse(limpio.length == 6 ? 'FF$limpio' : limpio, radix: 16);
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);

    final horarioAsync = ref.watch(horarioDocenteProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mi Horario',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualizar horario',
            onPressed: () => ref.invalidate(horarioDocenteProvider),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(horarioDocenteProvider),
        child: horarioAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_outlined,
                        size: 54, color: theme.colorScheme.error),
                    const SizedBox(height: 12),
                    Text(
                      err.toString().contains('404')
                          ? 'Todavía no hay un horario publicado para este período.'
                          : 'No se pudo cargar tu horario',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$err',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => ref.invalidate(horarioDocenteProvider),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (resumen) {
            final dias = resumen.diasConClases;

            if (dias.isEmpty || resumen.celdas.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(32),
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.event_busy_rounded,
                          size: 54,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No hay clases programadas',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Todavía no se ha publicado el horario escolar para el período actual.',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            _initTabController(dias);
            final diaHoy = DateUtilsBolivia.now().weekday;

            // Extraer materias asignadas únicas con sus cursos
            final Map<String, ({String nombre, String? color, Set<String> cursos, int totalHoras})>
                materiasMap = {};
            for (final c in resumen.celdas) {
              final key = c.materiaNombre;
              if (!materiasMap.containsKey(key)) {
                materiasMap[key] = (
                  nombre: c.materiaNombre,
                  color: c.materiaColor,
                  cursos: {if (c.cursoNombre.isNotEmpty) c.cursoNombre},
                  totalHoras: 1,
                );
              } else {
                final item = materiasMap[key]!;
                if (c.cursoNombre.isNotEmpty) {
                  item.cursos.add(c.cursoNombre);
                }
                materiasMap[key] = (
                  nombre: item.nombre,
                  color: item.color,
                  cursos: item.cursos,
                  totalHoras: item.totalHoras + 1,
                );
              }
            }

            return NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      children: [
                        // ── Banner Institucional Resumen ────────────────────────
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isDark
                                  ? const [Color(0xFFFACC15), Color(0xFFD97706)]
                                  : const [Color(0xFF0288D1), Color(0xFF01579B)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: (isDark
                                        ? const Color(0xFFFACC15)
                                        : const Color(0xFF0288D1))
                                    .withValues(alpha: 0.28),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: (isDark ? Colors.black : Colors.white)
                                      .withValues(alpha: 0.16),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.calendar_month_rounded,
                                  size: 28,
                                  color: isDark ? const Color(0xFF141414) : Colors.white,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Horario Escolar Docente',
                                      style: TextStyle(
                                        color: isDark
                                            ? const Color(0xFF141414)
                                            : Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16.5,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${resumen.totalHoras} periodos pedagógicos semanales · ${dias.length} días',
                                      style: TextStyle(
                                        color: isDark
                                            ? const Color(0xFF141414)
                                                .withValues(alpha: 0.85)
                                            : Colors.white.withValues(alpha: 0.9),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Resumen rápido en chips horizontales
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _ChipDatoResumen(
                                icon: Icons.schedule_rounded,
                                label: '${resumen.totalHoras} Periodos/semana',
                                accent: accent,
                              ),
                              const SizedBox(width: 8),
                              _ChipDatoResumen(
                                icon: Icons.menu_book_rounded,
                                label: '${materiasMap.length} Materias asignadas',
                                accent: accent,
                              ),
                              const SizedBox(width: 8),
                              _ChipDatoResumen(
                                icon: Icons.date_range_rounded,
                                label: '${dias.length} Días activos',
                                accent: accent,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _HorarioTabBarDelegate(
                    TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      indicatorColor: accent,
                      indicatorWeight: 3,
                      labelColor: accent,
                      unselectedLabelColor:
                          theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      tabs: dias.map((d) {
                        final esHoy = d == diaHoy;
                        final celdasCount = resumen.celdas
                            .where((c) => c.diaSemana == d)
                            .length;
                        return Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(diasSemana[d] ?? 'Día $d'),
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: esHoy
                                      ? accent.withValues(alpha: 0.2)
                                      : theme.colorScheme.onSurface
                                          .withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  esHoy ? 'HOY' : '$celdasCount',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: esHoy ? accent : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    theme.scaffoldBackgroundColor,
                  ),
                ),
              ],
              body: TabBarView(
                controller: _tabController,
                children: dias.map((dia) {
                  return _DiaTabContent(
                    dia: dia,
                    resumen: resumen,
                    accent: accent,
                    isDark: isDark,
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DiaTabContent extends StatelessWidget {
  const _DiaTabContent({
    required this.dia,
    required this.resumen,
    required this.accent,
    required this.isDark,
  });

  final int dia;
  final HorarioDocenteResumen resumen;
  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final celdasDelDia = resumen.celdas.where((c) => c.diaSemana == dia).toList()
      ..sort((a, b) => a.horaInicio.compareTo(b.horaInicio));

    final now = DateUtilsBolivia.now();
    final esHoy = dia == now.weekday;

    if (celdasDelDia.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.weekend_rounded,
                  size: 48,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
              const SizedBox(height: 10),
              Text(
                'Sin clases programadas este día',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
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
          accent: accent,
          isDark: isDark,
          esEnCurso: esEnCurso,
        );
      },
    );
  }
}

class _CeldaClaseCard extends StatelessWidget {
  const _CeldaClaseCard({
    required this.celda,
    required this.accent,
    required this.isDark,
    required this.esEnCurso,
  });

  final CeldaHorario celda;
  final Color accent;
  final bool isDark;
  final bool esEnCurso;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorMateria = _colorMateria(celda.materiaColor, accent);
    final horaInicio = _horaFormato(celda.horaInicio);
    final horaFin = _horaFormato(celda.horaFin);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.035) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: esEnCurso
              ? const Color(0xFF10B981)
              : theme.dividerColor.withValues(alpha: 0.16),
          width: esEnCurso ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: esEnCurso
                ? const Color(0xFF10B981).withValues(alpha: 0.18)
                : Colors.black.withValues(alpha: isDark ? 0.2 : 0.035),
            blurRadius: esEnCurso ? 12 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Columna de Horario
            Container(
              width: 70,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                color: esEnCurso
                    ? const Color(0xFF10B981).withValues(alpha: 0.12)
                    : colorMateria.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: esEnCurso
                      ? const Color(0xFF10B981).withValues(alpha: 0.3)
                      : colorMateria.withValues(alpha: 0.2),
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
                      color: esEnCurso ? const Color(0xFF10B981) : colorMateria,
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    width: 14,
                    height: 1.5,
                    color: (esEnCurso ? const Color(0xFF10B981) : colorMateria)
                        .withValues(alpha: 0.4),
                  ),
                  Text(
                    horaFin,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (esEnCurso)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xFF10B981).withValues(alpha: 0.4),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.fiber_manual_record_rounded,
                                  size: 8, color: Color(0xFF10B981)),
                              SizedBox(width: 4),
                              Text(
                                'EN CURSO',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),

                  // Cursos asignados y Bloque
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (celda.cursoNombre.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorMateria.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            celda.cursoNombre,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: colorMateria,
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          celda.bloqueNombre,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Aula y etiqueta personalizada si existe
                  Row(
                    children: [
                      if (celda.aula != null && celda.aula!.isNotEmpty) ...[
                        Icon(Icons.meeting_room_outlined,
                            size: 14,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.5)),
                        const SizedBox(width: 4),
                        Text(
                          celda.aula!,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.75),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (celda.etiquetaPersonalizada != null &&
                          celda.etiquetaPersonalizada!.isNotEmpty) ...[
                        Icon(Icons.label_outline_rounded,
                            size: 13,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.5)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            celda.etiquetaPersonalizada!,
                            style: TextStyle(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.65),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipDatoResumen extends StatelessWidget {
  const _ChipDatoResumen({
    required this.icon,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _HorarioTabBarDelegate extends SliverPersistentHeaderDelegate {
  _HorarioTabBarDelegate(this._tabBar, this._backgroundColor);

  final TabBar _tabBar;
  final Color _backgroundColor;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: _backgroundColor,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_HorarioTabBarDelegate oldDelegate) {
    return false;
  }
}