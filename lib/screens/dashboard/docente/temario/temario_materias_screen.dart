// screens/dashboard/docente/temario/temario_materias_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import 'temario_detalle_screen.dart';

class TemarioMateriasScreen extends ConsumerWidget {
  const TemarioMateriasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Reusamos mis-materias de Notas: trae grado_materia_id, que es lo único
    // que necesita el temario (no depende del trimestre).
    final materiasAsync = ref.watch(misMateriasNotasProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Temario')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misMateriasNotasProvider),
        child: materiasAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [Padding(padding: const EdgeInsets.all(24), child: Text('No se pudo cargar tus materias: $e'))],
          ),
          data: (materias) {
            // dedupe por grado_materia_id — es igual en los 3 trimestres
            final vistos = <int>{};
            final unicas = <MateriaDocenteNotas>[];
            for (final m in materias) {
              if (vistos.add(m.gradoMateriaId)) unicas.add(m);
            }
            if (unicas.isEmpty) {
              return ListView(
                children: const [Padding(padding: EdgeInsets.all(24), child: Text('No tenés materias asignadas.'))],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: unicas.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final m = unicas[i];
                final theme = Theme.of(context);
                final gradient = LinearGradient(colors: [theme.colorScheme.primary, theme.colorScheme.secondary]);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TemarioDetalleScreen(
                        gradoMateriaId: m.gradoMateriaId,
                        materiaNombre: m.materiaNombre,
                        gradoNombre: m.gradoNombre,
                        paraleloNombre: m.paraleloNombre,
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(9)),
                          child: const Icon(Icons.auto_stories_rounded, size: 18, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                              Text('${m.gradoNombre} "${m.paraleloNombre}"',
                                  style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.grey),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}