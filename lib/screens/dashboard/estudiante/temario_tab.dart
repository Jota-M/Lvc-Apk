import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materiales.dart';
import '../../../providers/materiales_provider.dart';
import 'tema_contenido_screen.dart';
import 'widgets/estudiante_module_ui.dart';

const Color _colorProgreso = Color(0xFF10B981);

IconData _iconoEstadoProgreso(String estado) {
  switch (estado) {
    case 'completado':
      return Icons.check_circle_rounded;
    case 'en_progreso':
      return Icons.timelapse_rounded;
    case 'revisando':
      return Icons.rate_review_outlined;
    default:
      return Icons.radio_button_unchecked_rounded;
  }
}

Color _colorEstadoProgreso(String estado) {
  switch (estado) {
    case 'completado':
      return const Color(0xFF10B981);
    case 'en_progreso':
      return const Color(0xFF3B82F6);
    case 'revisando':
      return const Color(0xFF8B5CF6);
    default:
      return const Color(0xFF9CA3AF);
  }
}

class TemarioTab extends ConsumerWidget {
  const TemarioTab({
    super.key,
    required this.gradoMateriaId,
    required this.asignacionDocenteId,
  });

  final int gradoMateriaId;
  final int asignacionDocenteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final temarioAsync = ref.watch(temarioProvider(gradoMateriaId));

    return RefreshIndicator(
      color: p.accent,
      onRefresh: () async => ref.invalidate(temarioProvider(gradoMateriaId)),
      child: temarioAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
        error: (e, _) => EstudiantePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No se pudo cargar el temario.\n$e',
          onRetry: () => ref.invalidate(temarioProvider(gradoMateriaId)),
        ),
        data: (unidades) {
          if (unidades.isEmpty) {
            return const EstudiantePullToRefreshState(
              icon: Icons.auto_stories_outlined,
              mensaje:
                  'El docente todavía no publicó el temario de esta materia.',
            );
          }
          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            itemCount: unidades.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return _ResumenTemario(unidades: unidades);
              final unidad = unidades[i - 1];
              return _UnidadTile(
                unidad: unidad,
                expandidaInicial: i == 1,
                asignacionDocenteId: asignacionDocenteId,
                gradoMateriaId: gradoMateriaId,
              );
            },
          );
        },
      ),
    );
  }
}

class _ResumenTemario extends StatelessWidget {
  const _ResumenTemario({required this.unidades});
  final List<TemarioUnidad> unidades;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final totalTemas = unidades.fold<int>(0, (a, u) => a + u.totalTemas);
    final completados = unidades.fold<int>(0, (a, u) => a + u.temasCompletados);
    final pct = totalTemas == 0 ? 0.0 : completados / totalTemas;

    return EstudianteSurfaceCard(
      highlighted: true,
      accentOverride: _colorProgreso,
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const EstudianteIconBox(
                icon: Icons.trending_up_rounded,
                color: _colorProgreso,
                size: 40,
                iconSize: 21,
                borderRadius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mi avance en el temario',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: p.titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$completados de $totalTemas temas completados',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.subtitleColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${(pct * 100).round()}%',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  color: _colorProgreso,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: pct.clamp(0, 1),
              minHeight: 7,
              backgroundColor:
                  _colorProgreso.withValues(alpha: p.isDark ? 0.18 : 0.12),
              valueColor: const AlwaysStoppedAnimation(_colorProgreso),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnidadTile extends StatelessWidget {
  const _UnidadTile({
    required this.unidad,
    required this.expandidaInicial,
    required this.asignacionDocenteId,
    required this.gradoMateriaId,
  });

  final TemarioUnidad unidad;
  final bool expandidaInicial;
  final int asignacionDocenteId;
  final int gradoMateriaId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = SelectorHijosPalette.of(context);
    final progreso = unidad.totalTemas == 0
        ? 0.0
        : unidad.temasCompletados / unidad.totalTemas;
    final dividerColor = p.isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE5EEF6);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: p.isDark
              ? Colors.white.withValues(alpha: 0.12)
              : p.accent.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.30)
                : const Color(0xFF0288D1).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ExpansionTile(
            initiallyExpanded: expandidaInicial,
            iconColor: p.isDark ? p.accent : p.accentDark,
            collapsedIconColor: p.subtitleColor,
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
            title: Text(
              'Unidad ${unidad.numeroUnidad} · ${unidad.unidadTitulo}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14.2,
                color: p.titleColor,
              ),
            ),
            subtitle: unidad.totalTemas > 0
                ? Padding(
                    padding: const EdgeInsets.only(top: 7, bottom: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progreso.clamp(0, 1),
                            minHeight: 5,
                            backgroundColor: _colorProgreso.withValues(
                              alpha: p.isDark ? 0.16 : 0.10,
                            ),
                            valueColor:
                                const AlwaysStoppedAnimation(_colorProgreso),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${unidad.temasCompletados}/${unidad.totalTemas} temas completados',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  )
                : null,
            children: unidad.temas.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Text(
                        'Sin temas publicados en esta unidad.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: p.subtitleColor,
                        ),
                      ),
                    ),
                  ]
                : [
                    for (var i = 0; i < unidad.temas.length; i++) ...[
                      Container(height: 1, color: dividerColor),
                      _TemaTile(
                        tema: unidad.temas[i],
                        asignacionDocenteId: asignacionDocenteId,
                        gradoMateriaId: gradoMateriaId,
                      ),
                    ],
                  ],
          ),
        ),
      ),
    );
  }
}

class _TemaTile extends StatelessWidget {
  const _TemaTile({
    required this.tema,
    required this.asignacionDocenteId,
    required this.gradoMateriaId,
  });

  final TemarioTema tema;
  final int asignacionDocenteId;
  final int gradoMateriaId;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorEstadoProgreso(tema.estadoProgreso);
    final tieneDescripcion =
        tema.temaDescripcion != null && tema.temaDescripcion!.trim().isNotEmpty;

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TemaContenidoScreen(
            temaId: tema.temaId,
            temaTituloFallback: tema.temaTitulo,
            asignacionDocenteId: asignacionDocenteId,
            materialesDisponibles: tema.materialesDisponibles,
            estadoProgresoInicial: tema.estadoProgreso,
            gradoMateriaId: gradoMateriaId,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                _iconoEstadoProgreso(tema.estadoProgreso),
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${tema.numeroTema}. ${tema.temaTitulo}',
                    style: TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w700,
                      color: p.titleColor,
                    ),
                  ),
                  if (tieneDescripcion) ...[
                    const SizedBox(height: 3),
                    Text(
                      tema.temaDescripcion!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.subtitleColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      if (tema.nivelDificultad != null)
                        EstudianteBadgePill(
                          label: tema.nivelDificultad!,
                          color: color,
                        ),
                      if (tema.duracionEstimada != null)
                        EstudianteBadgePill(
                          label: '${tema.duracionEstimada} min',
                          color: p.subtitleColor,
                        ),
                      EstudianteBadgePill(
                        label: tema.materialesDisponibles > 0
                            ? '${tema.materialesDisponibles} material${tema.materialesDisponibles == 1 ? '' : 'es'}'
                            : 'Sin materiales',
                        color: tema.materialesDisponibles > 0
                            ? const Color(0xFF3B82F6)
                            : p.subtitleColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: p.subtitleColor,
            ),
          ],
        ),
      ),
    );
  }
}
