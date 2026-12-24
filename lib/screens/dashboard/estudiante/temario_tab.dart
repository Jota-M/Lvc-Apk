import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materiales.dart';
import '../../../providers/materiales_provider.dart';
import 'tema_contenido_screen.dart';

const Color _colorProgreso = Color(0xFF10B981);

IconData _iconoEstadoProgreso(String estado) {
  switch (estado) {
    case 'completado':
      return Icons.check_circle;
    case 'en_progreso':
      return Icons.timelapse;
    case 'revisando':
      return Icons.rate_review_outlined;
    default:
      return Icons.radio_button_unchecked;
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
      return Colors.grey;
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
    final temarioAsync = ref.watch(temarioProvider(gradoMateriaId));

    return temarioAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar el temario: $e')),
      data: (unidades) {
        if (unidades.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'El docente todavía no publicó el temario de esta materia.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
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
    );
  }
}

class _ResumenTemario extends StatelessWidget {
  const _ResumenTemario({required this.unidades});
  final List<TemarioUnidad> unidades;

  @override
  Widget build(BuildContext context) {
    final totalTemas = unidades.fold<int>(0, (a, u) => a + u.totalTemas);
    final completados = unidades.fold<int>(0, (a, u) => a + u.temasCompletados);
    final pct = totalTemas == 0 ? 0.0 : completados / totalTemas;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _colorProgreso.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _colorProgreso.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mi avance en el temario',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    '$completados de $totalTemas temas completados',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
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
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              backgroundColor: _colorProgreso.withValues(alpha: 0.12),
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
    final progreso = unidad.totalTemas == 0
        ? 0.0
        : unidad.temasCompletados / unidad.totalTemas;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: expandidaInicial,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          title: Text(
            'Unidad ${unidad.numeroUnidad} · ${unidad.unidadTitulo}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          subtitle: unidad.totalTemas > 0
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progreso,
                          minHeight: 5,
                          backgroundColor: _colorProgreso.withValues(
                            alpha: 0.1,
                          ),
                          valueColor: const AlwaysStoppedAnimation(
                            _colorProgreso,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${unidad.temasCompletados}/${unidad.totalTemas} temas completados',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                )
              : null,
          children: unidad.temas.isEmpty
              ? [
                  const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('Sin temas publicados en esta unidad.'),
                  ),
                ]
              : unidad.temas
                    .map(
                      (tema) => _TemaTile(
                        tema: tema,
                        asignacionDocenteId: asignacionDocenteId,
                        gradoMateriaId: gradoMateriaId,
                      ),
                    )
                    .toList(),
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                _iconoEstadoProgreso(tema.estadoProgreso),
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${tema.numeroTema}. ${tema.temaTitulo}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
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
                        color: Colors.grey.shade600,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (tema.nivelDificultad != null)
                        _MiniTag(label: tema.nivelDificultad!, color: color),
                      if (tema.duracionEstimada != null)
                        _MiniTag(
                          label: '${tema.duracionEstimada} min',
                          color: Colors.grey,
                        ),
                      _MiniTag(
                        label: tema.materialesDisponibles > 0
                            ? '${tema.materialesDisponibles} material(es)'
                            : 'Sin materiales',
                        color: tema.materialesDisponibles > 0
                            ? const Color(0xFF3B82F6)
                            : Colors.grey,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 18, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
