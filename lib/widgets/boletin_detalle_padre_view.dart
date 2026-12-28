import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../models/boletin_item.dart';
import '../models/libreta_escolar.dart';
import '../providers/padre_notas_provider.dart';

const Map<String, ({String label, Color color, int pct})> _dimConfig = {
  'SER': (label: 'Ser', color: Color(0xFF10B981), pct: 10),
  'SAB': (label: 'Saber', color: Color(0xFF3B82F6), pct: 40),
  'HAC': (label: 'Hacer', color: Color(0xFFF59E0B), pct: 45),
  'AUT': (label: 'Autoeval.', color: Color(0xFF8B5CF6), pct: 5),
};

const Map<String, Color> _campoInicialColors = {
  'INI-COM': Color(0xFFEC4899),
  'INI-CON': Color(0xFF3B82F6),
  'INI-BIO': Color(0xFF10B981),
  'INI-SOC': Color(0xFFF59E0B),
};

const List<String> _mesesCortos = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

Color _colorNivelNota(double? nota, bool isDark) {
  if (nota == null) {
    return isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  }
  if (nota >= 85) return const Color(0xFF10B981);
  if (nota >= 70) return const Color(0xFF3B82F6);
  if (nota >= 51) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

Color _parseHexColor(String? hex, Color fallback) {
  if (hex == null || hex.trim().isEmpty) return fallback;
  final clean = hex.trim().replaceFirst('#', '');
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  } else if (clean.length == 8) {
    final val = int.tryParse(clean, radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

String _formatFechaCorta(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '—';
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return raw;
  return '${parsed.day} ${_mesesCortos[parsed.month - 1]}';
}

// ═══════════════════════════════════════════════════════════════
// PRIMARIA / SECUNDARIA — BOLETÍN DETALLADO POR DIMENSIONES
// ═══════════════════════════════════════════════════════════════

class BoletinDetallePadreView extends StatelessWidget {
  const BoletinDetallePadreView({
    super.key,
    required this.boletin,
    required this.matriculaId,
    required this.periodoEvaluacionId,
    this.evaluacionesOverride,
  });

  final List<BoletinItem> boletin;
  final int matriculaId;
  final int periodoEvaluacionId;
  final AsyncValue<List<CalificacionEvaluacionPadre>>? evaluacionesOverride;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    if (boletin.isEmpty) {
      return _EmptyState(
        icon: Icons.school_outlined,
        title: 'No hay notas registradas para este trimestre',
        subtitle: 'Las notas aparecerán cuando el docente las registre',
      );
    }

    final aprobadas = boletin.where((b) => b.aprobado).length;
    final reprobadas =
        boletin.where((b) => !b.aprobado && b.notaFinal != null).length;
    final sinNota = boletin.where((b) => b.notaFinal == null).length;
    final conNota = boletin.where((b) => b.notaFinal != null).toList();
    final promedio = conNota.isEmpty
        ? null
        : conNota.map((b) => b.notaFinal!).reduce((a, b) => a + b) /
            conNota.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // 2×2 Stat Cards
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Aprobadas',
                value: '$aprobadas',
                subtitle: 'de ${boletin.length} materias',
                color: const Color(0xFF10B981),
                icon: Icons.check_circle_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Reprobadas',
                value: '$reprobadas',
                subtitle: reprobadas > 0 ? 'bajo el mínimo' : 'ninguna en riesgo',
                color: const Color(0xFFEF4444),
                icon: Icons.cancel_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Sin nota',
                value: '$sinNota',
                subtitle: sinNota > 0 ? 'por calificar' : 'todas evaluadas',
                color: const Color(0xFF6B7280),
                icon: Icons.hourglass_empty_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Promedio',
                value: promedio != null ? formatNota(promedio) : '—',
                subtitle: 'sobre 100 pts',
                color: primary,
                icon: Icons.bar_chart_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Tarjetas desplegables por materia
        for (final item in boletin)
          _TarjetaMateriaExpandible(
            item: item,
            matriculaId: matriculaId,
            periodoEvaluacionId: periodoEvaluacionId,
            evaluacionesOverride: evaluacionesOverride,
          ),
      ],
    );
  }
}

class _TarjetaMateriaExpandible extends ConsumerStatefulWidget {
  const _TarjetaMateriaExpandible({
    required this.item,
    required this.matriculaId,
    required this.periodoEvaluacionId,
    this.evaluacionesOverride,
  });

  final BoletinItem item;
  final int matriculaId;
  final int periodoEvaluacionId;
  final AsyncValue<List<CalificacionEvaluacionPadre>>? evaluacionesOverride;

  @override
  ConsumerState<_TarjetaMateriaExpandible> createState() =>
      _TarjetaMateriaExpandibleState();
}

class _TarjetaMateriaExpandibleState
    extends ConsumerState<_TarjetaMateriaExpandible> {
  bool _expandido = false;
  int _vista = 0; // 0: Todas, 1: Por dimensión

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final item = widget.item;
    final color = _colorNivelNota(item.notaFinal, isDark);
    final borderLine = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14161C) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: _expandido ? 0.45 : 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(
              alpha: _expandido
                  ? (isDark ? 0.18 : 0.14)
                  : (isDark ? 0.08 : 0.06),
            ),
            blurRadius: _expandido ? 18 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 3,
            color: color,
          ),
          InkWell(
            onTap: () => setState(() => _expandido = !_expandido),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nota final destacada en cuadrado con degradado
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          color,
                          Color.lerp(color, Colors.black, 0.15)!,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: item.notaFinal != null
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  formatNota(item.notaFinal!),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    height: 1,
                                  ),
                                ),
                                Text(
                                  '/100',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          : const Icon(
                              Icons.hourglass_empty_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Nombre, estado y 4 barras de dimensión
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.materiaNombre,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Column(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: color.withValues(
                                      alpha: isDark ? 0.18 : 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    _expandido
                                        ? Icons.expand_less_rounded
                                        : Icons.expand_more_rounded,
                                    size: 18,
                                    color: color,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _expandido ? 'cerrar' : 'ver notas',
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (item.notaFinal != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(
                                    alpha: isDark ? 0.2 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: color.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  item.aprobado ? 'Aprobado' : 'Reprobado',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: color,
                                  ),
                                ),
                              ),
                            Text(
                              'Mínimo aprobación: ${formatNota(item.notaMinima)} pts',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _BarraDimension(codigo: 'SER', nota: item.notaSer),
                        _BarraDimension(codigo: 'SAB', nota: item.notaSaber),
                        _BarraDimension(codigo: 'HAC', nota: item.notaHacer),
                        _BarraDimension(codigo: 'AUT', nota: item.notaAuto),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Sección desplegable con evaluaciones individuales
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 240),
            crossFadeState: _expandido
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: _expandido
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Divider(height: 1, color: borderLine),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: _EvaluacionesMateriaPanel(
                          matriculaId: widget.matriculaId,
                          periodoEvaluacionId: widget.periodoEvaluacionId,
                          materiaCodigo: item.materiaCodigo,
                          materiaNombre: item.materiaNombre,
                          accentColor: color,
                          vista: _vista,
                          onVistaChanged: (v) => setState(() => _vista = v),
                          evaluacionesOverride: widget.evaluacionesOverride,
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _EvaluacionesMateriaPanel extends ConsumerWidget {
  const _EvaluacionesMateriaPanel({
    required this.matriculaId,
    required this.periodoEvaluacionId,
    required this.materiaCodigo,
    required this.materiaNombre,
    required this.accentColor,
    required this.vista,
    required this.onVistaChanged,
    this.evaluacionesOverride,
  });

  final int matriculaId;
  final int periodoEvaluacionId;
  final String materiaCodigo;
  final String materiaNombre;
  final Color accentColor;
  final int vista;
  final ValueChanged<int> onVistaChanged;
  final AsyncValue<List<CalificacionEvaluacionPadre>>? evaluacionesOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final AsyncValue<List<CalificacionEvaluacionPadre>> asyncCalifs =
        evaluacionesOverride ??
            ref.watch(
              calificacionesDetalleHijoProvider(
                (matriculaId, periodoEvaluacionId),
              ),
            );

    return asyncCalifs.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'No se pudieron cargar las evaluaciones.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ),
      data: (todas) {
        final tieneCampoMateria = todas.any(
          (c) =>
              (c.materiaCodigo != null && c.materiaCodigo!.trim().isNotEmpty) ||
              (c.materiaNombre != null && c.materiaNombre!.trim().isNotEmpty),
        );
        final lista = tieneCampoMateria
            ? todas.where((c) {
                if (materiaCodigo.isNotEmpty &&
                    c.materiaCodigo != null &&
                    c.materiaCodigo!.trim().toLowerCase() ==
                        materiaCodigo.trim().toLowerCase()) {
                  return true;
                }
                if (materiaNombre.isNotEmpty &&
                    c.materiaNombre != null &&
                    c.materiaNombre!.trim().toLowerCase() ==
                        materiaNombre.trim().toLowerCase()) {
                  return true;
                }
                return false;
              }).toList()
            : todas;

        if (lista.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'No hay evaluaciones registradas aún',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MiniSegmentedToggle(
              options: const [
                (icon: Icons.view_list_rounded, label: 'Todas'),
                (icon: Icons.account_tree_rounded, label: 'Por dimensión'),
              ],
              selectedIndex: vista,
              accentColor: accentColor,
              onChanged: onVistaChanged,
            ),
            const SizedBox(height: 12),
            if (vista == 0)
              for (final ev in lista)
                _EvaluacionTile(
                  ev: ev,
                  fallbackColor: accentColor,
                  mostrarDimension: true,
                  isDark: isDark,
                )
            else
              ...['SER', 'SAB', 'HAC', 'AUT'].map((cod) {
                final evalsDim = lista
                    .where(
                      (c) => (c.dimensionCodigo ?? '').toUpperCase() == cod,
                    )
                    .toList();
                if (evalsDim.isEmpty) return const SizedBox.shrink();
                final cfg = _dimConfig[cod]!;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 16,
                            decoration: BoxDecoration(
                              color: cfg.color,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            cfg.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: cfg.color,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${cfg.pct}%',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final ev in evalsDim)
                        _EvaluacionTile(
                          ev: ev,
                          fallbackColor: cfg.color,
                          mostrarDimension: false,
                          isDark: isDark,
                        ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _EvaluacionTile extends StatelessWidget {
  const _EvaluacionTile({
    required this.ev,
    required this.fallbackColor,
    required this.mostrarDimension,
    required this.isDark,
  });

  final CalificacionEvaluacionPadre ev;
  final Color fallbackColor;
  final bool mostrarDimension;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cod = (ev.dimensionCodigo ?? '').toUpperCase();
    final dimCfg = _dimConfig[cod];
    final color = dimCfg?.color ?? fallbackColor;
    final nota = ev.puntajeObtenido;
    final pct = (nota != null && ev.puntajeMaximo > 0)
        ? ((nota / ev.puntajeMaximo) * 100).round()
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.03)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ev.evaluacionNombre,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (mostrarDimension && dimCfg != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: dimCfg.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          dimCfg.label,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: dimCfg.color,
                          ),
                        ),
                      ),
                    if (ev.evaluacionTipo != null &&
                        ev.evaluacionTipo!.trim().isNotEmpty)
                      Text(
                        ev.evaluacionTipo!,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.58),
                        ),
                      ),
                    Text(
                      _formatFechaCorta(ev.evaluacionFecha),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    if (ev.estaAusente)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Ausente',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (nota != null)
                Text(
                  '${formatNota(nota)}/${formatNota(ev.puntajeMaximo)}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                )
              else
                Text(
                  '—',
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
                  ),
                ),
              if (pct != null)
                Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: color.withValues(alpha: 0.85),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarraDimension extends StatelessWidget {
  const _BarraDimension({required this.codigo, required this.nota});

  final String codigo;
  final double? nota;

  @override
  Widget build(BuildContext context) {
    final cfg = _dimConfig[codigo]!;
    final valor = (nota ?? 0).clamp(0.0, 100.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: cfg.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                cfg.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${cfg.pct}%',
                style: TextStyle(
                  fontSize: 9.5,
                  color: isDark ? Colors.grey.shade500 : Colors.grey.shade400,
                ),
              ),
              const Spacer(),
              Text(
                nota != null ? formatNota(nota!) : '—',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: nota != null ? cfg.color : Colors.grey.shade400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: valor / 100,
              minHeight: 5.5,
              backgroundColor: cfg.color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(cfg.color),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// EDUCACIÓN INICIAL — BOLETÍN CUALITATIVO DETALLADO
// ═══════════════════════════════════════════════════════════════

class BoletinCualitativoInicialView extends ConsumerWidget {
  const BoletinCualitativoInicialView({
    super.key,
    required this.matriculaId,
    required this.periodoId,
    required this.periodoNombre,
  });

  final int matriculaId;
  final int periodoId;
  final String periodoNombre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final detalleAsync = ref.watch(
      inicialDetalleHijoProvider((matriculaId, periodoId)),
    );

    return detalleAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'No se pudo cargar el detalle cualitativo',
        subtitle: '$e',
      ),
      data: (data) {
        final informe = data.informe;
        final cotejos = data.cotejos;

        final total = cotejos.length;
        final evaluados = cotejos.where((c) => c.nivelCodigo != null).length;
        final plenosOptimos = cotejos
            .where((c) => c.nivelCodigo == 'DP' || c.nivelCodigo == 'DO')
            .length;
        final enProceso = cotejos
            .where((c) => c.nivelCodigo == 'ED' || c.nivelCodigo == 'DA')
            .length;
        final sinNota = cotejos.where((c) => c.nivelCodigo == null).length;
        final pctGlobal =
            total > 0 ? ((plenosOptimos / total) * 100).round() : 0;

        // Agrupar indicadores por campo de saberes
        final grupos = <String, ({String nombre, String codigo, List<CotejoInicialItem> items})>{};
        for (final c in cotejos) {
          final key = c.campoCodigo.isNotEmpty ? c.campoCodigo : 'GENERAL';
          grupos.putIfAbsent(
            key,
            () => (nombre: c.campoNombre, codigo: key, items: []),
          );
          grupos[key]!.items.add(c);
        }
        final camposLista = grupos.values.toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // 2×2 Stat Cards
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Desarrollo Pleno',
                    value: '$plenosOptimos',
                    subtitle: 'pleno u óptimo (DP/DO)',
                    color: const Color(0xFF10B981),
                    icon: Icons.check_circle_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'En Proceso',
                    value: '$enProceso',
                    subtitle: 'en fortalecimiento',
                    color: const Color(0xFFF59E0B),
                    icon: Icons.star_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Por Valorar',
                    value: '$sinNota',
                    subtitle: 'pendientes',
                    color: const Color(0xFF6B7280),
                    icon: Icons.hourglass_empty_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Avance General',
                    value: '$pctGlobal%',
                    subtitle: '$evaluados/$total observados',
                    color: primary,
                    icon: Icons.bar_chart_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Informe cualitativo narrativo
            if (informe != null && informe.textoInforme.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF14161C) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: primary.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 18,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Informe Cualitativo · $periodoNombre',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      informe.textoInforme,
                      textAlign: TextAlign.justify,
                      style: const TextStyle(fontSize: 12.5, height: 1.55),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (camposLista.isEmpty)
              const _EmptyState(
                icon: Icons.child_care_rounded,
                title: 'Sin indicadores registrados aún',
                subtitle: 'Los indicadores aparecerán cuando el docente los cargue',
              )
            else
              for (var i = 0; i < camposLista.length; i++)
                _TarjetaCampoInicial(
                  nombre: camposLista[i].nombre,
                  codigo: camposLista[i].codigo,
                  items: camposLista[i].items,
                  initiallyExpanded: i == 0,
                ),
          ],
        );
      },
    );
  }
}

class _TarjetaCampoInicial extends StatefulWidget {
  const _TarjetaCampoInicial({
    required this.nombre,
    required this.codigo,
    required this.items,
    required this.initiallyExpanded,
  });

  final String nombre;
  final String codigo;
  final List<CotejoInicialItem> items;
  final bool initiallyExpanded;

  @override
  State<_TarjetaCampoInicial> createState() => _TarjetaCampoInicialState();
}

class _TarjetaCampoInicialState extends State<_TarjetaCampoInicial> {
  late bool _expandido = widget.initiallyExpanded;
  int _filtro = 0; // 0: Todos, 1: Solo evaluados

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = _campoInicialColors[widget.codigo] ?? const Color(0xFF3B82F6);
    final total = widget.items.length;
    final evaluados = widget.items.where((i) => i.nivelCodigo != null).length;
    final plenos = widget.items
        .where((i) => i.nivelCodigo == 'DP' || i.nivelCodigo == 'DO')
        .length;
    final pct = total > 0 ? ((plenos / total) * 100).round() : 0;
    final visibles = _filtro == 1
        ? widget.items.where((i) => i.nivelCodigo != null).toList()
        : widget.items;
    final borderLine = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14161C) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: _expandido ? 0.42 : 0.22),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 3, color: color),
          InkWell(
            onTap: () => setState(() => _expandido = !_expandido),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          color,
                          Color.lerp(color, Colors.black, 0.14)!,
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$pct%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                        Text(
                          'LOGRO',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                widget.nombre,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              _expandido
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              size: 20,
                              color: color,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$evaluados de $total indicadores observados',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.58),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct / 100,
                            minHeight: 6,
                            backgroundColor: color.withValues(alpha: 0.14),
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _expandido
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Divider(height: 1, color: borderLine),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _MiniSegmentedToggle(
                        options: const [
                          (icon: Icons.view_list_rounded, label: 'Todos'),
                          (
                            icon: Icons.check_circle_outline_rounded,
                            label: 'Solo evaluados',
                          ),
                        ],
                        selectedIndex: _filtro,
                        accentColor: color,
                        onChanged: (v) => setState(() => _filtro = v),
                      ),
                      const SizedBox(height: 10),
                      if (visibles.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'Aún no hay indicadores evaluados en este campo.',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                        )
                      else
                        for (final ind in visibles)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.03)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: borderLine),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ind.indicadorDescripcion,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (ind.nivelCodigo != null) ...[
                                  Builder(
                                    builder: (context) {
                                      final nColor = _parseHexColor(
                                        ind.nivelColor,
                                        color,
                                      );
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: nColor,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${ind.nivelCodigo} · ${ind.nivelNombre ?? 'Registrado'}',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ] else
                                  Text(
                                    'Pendiente de valoración',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontStyle: FontStyle.italic,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                if (ind.observaciones != null &&
                                    ind.observaciones!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    ind.observaciones!.trim(),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      height: 1.35,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.68),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// HELPERS COMPARTIDOS
// ═══════════════════════════════════════════════════════════════

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconFg = color.computeLuminance() > 0.58
        ? const Color(0xFF0B0E11)
        : Colors.white;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isDark ? const Color(0xFF14161C) : Colors.white,
        border: Border.all(color: color.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.14 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 3, color: color),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: color,
                      ),
                      child: Icon(icon, size: 18, color: iconFg),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: color,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniSegmentedToggle extends StatelessWidget {
  const _MiniSegmentedToggle({
    required this.options,
    required this.selectedIndex,
    required this.accentColor,
    required this.onChanged,
  });

  final List<({IconData icon, String label})> options;
  final int selectedIndex;
  final Color accentColor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.04),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < options.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onChanged(i),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: selectedIndex == i
                      ? accentColor.withValues(alpha: isDark ? 0.22 : 0.14)
                      : Colors.transparent,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      options[i].icon,
                      size: 14,
                      color: selectedIndex == i
                          ? accentColor
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      options[i].label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selectedIndex == i
                            ? accentColor
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.6),
                      ),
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

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
