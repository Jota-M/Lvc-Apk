// screens/dashboard/docente/notas/notas_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import 'materia_notas_detalle_screen.dart';

/// Agrupa las filas de mis-materias (una por trimestre) en una sola card
/// por materia+paralelo, para que el docente no vea 3 cards casi idénticas.
class _GrupoMateria {
  final String materiaNombre;
  final String gradoNombre;
  final String paraleloNombre;
  final String? materiaColor;
  final List<MateriaDocenteNotas> trimestres;

  _GrupoMateria({
    required this.materiaNombre,
    required this.gradoNombre,
    required this.paraleloNombre,
    required this.materiaColor,
    required this.trimestres,
  });

  /// Totales agregados de los 3 trimestres, para el resumen de la card.
  int get totalEstudiantes => trimestres.isEmpty ? 0 : trimestres.first.totalEstudiantes;
  int get totalEvaluaciones => trimestres.fold(0, (s, m) => s + m.totalEvaluaciones);
  int get totalNotas => trimestres.fold(0, (s, m) => s + m.calificacionesRegistradas);
}

List<_GrupoMateria> _agrupar(List<MateriaDocenteNotas> materias) {
  final mapa = <String, _GrupoMateria>{};
  for (final m in materias) {
    final key = '${m.materiaNombre}|${m.gradoNombre}|${m.paraleloNombre}';
    mapa.putIfAbsent(
      key,
          () => _GrupoMateria(
        materiaNombre: m.materiaNombre,
        gradoNombre: m.gradoNombre,
        paraleloNombre: m.paraleloNombre,
        materiaColor: m.materiaColor,
        trimestres: [],
      ),
    );
    mapa[key]!.trimestres.add(m);
  }
  return mapa.values.toList();
}

class NotasScreen extends ConsumerWidget {
  const NotasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materiasAsync = ref.watch(misMateriasNotasProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notas y Calificaciones')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misMateriasNotasProvider),
        child: materiasAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(padding: const EdgeInsets.all(24), child: Text('No se pudo cargar tus materias: $e')),
            ],
          ),
          data: (materias) {
            if (materias.isEmpty) {
              return ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No tenés materias asignadas para este período académico.'),
                  ),
                ],
              );
            }
            final grupos = _agrupar(materias);
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: grupos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _MateriaCard(grupo: grupos[i]),
            );
          },
        ),
      ),
    );
  }
}

class _MateriaCard extends StatelessWidget {
  const _MateriaCard({required this.grupo});
  final _GrupoMateria grupo;

  void _abrirSelectorTrimestre(BuildContext context) {
    if (grupo.trimestres.length == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MateriaNotasDetalleScreen(materia: grupo.trimestres.first)),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SelectorTrimestreSheet(grupo: grupo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gradient = LinearGradient(colors: [theme.colorScheme.primary, theme.colorScheme.secondary]);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _abrirSelectorTrimestre(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(9)),
                  child: const Icon(Icons.menu_book_rounded, size: 18, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(grupo.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(
                        '${grupo.gradoNombre} "${grupo.paraleloNombre}"',
                        style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MiniStat(label: 'Estudiantes', valor: grupo.totalEstudiantes, color: const Color(0xFF3B82F6)),
                _MiniStat(label: 'Evaluaciones', valor: grupo.totalEvaluaciones, color: const Color(0xFF8B5CF6)),
                _MiniStat(label: 'Notas', valor: grupo.totalNotas, color: theme.colorScheme.primary),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.calendar_view_month_outlined, size: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                const SizedBox(width: 6),
                Text(
                  grupo.trimestres.length == 1
                      ? grupo.trimestres.first.trimestreNombre ?? grupo.trimestres.first.periodoNombre
                      : 'Tocá para elegir el trimestre',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface.withValues(alpha: 0.55)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectorTrimestreSheet extends StatelessWidget {
  const _SelectorTrimestreSheet({required this.grupo});
  final _GrupoMateria grupo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(grupo.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('${grupo.gradoNombre} "${grupo.paraleloNombre}" · elegí el trimestre',
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 16),
            ...grupo.trimestres.map((m) {
              final totalCalificados = m.aprobados + m.reprobados;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => MateriaNotasDetalleScreen(materia: m)));
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.trimestreNombre ?? m.periodoNombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                              const SizedBox(height: 4),
                              Text(
                                '${m.totalEvaluaciones} evaluaciones · ${m.calificacionesRegistradas} notas'
                                    '${totalCalificados > 0 ? ' · ${m.aprobados}/$totalCalificados aprobados' : ''}',
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.valor, required this.color});
  final String label;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$valor', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: const TextStyle(fontSize: 9.5, color: Colors.grey)),
        ],
      ),
    );
  }
}