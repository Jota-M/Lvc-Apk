import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/hijo.dart';
import '../../../providers/padre_notas_provider.dart';
import '../../../widgets/boletin_view.dart';

/// Notas de un hijo puntual. Mismo diseño que la pantalla de notas del
/// estudiante (comparten BoletinView) — acá lo único distinto es que
/// los datos se piden con la matrícula del hijo, no la propia.
class NotasScreen extends ConsumerWidget {
  const NotasScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    if (hijo.periodoAcademicoId == null || hijo.matriculaId == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Notas · ${hijo.nombres}')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Este estudiante no tiene una matrícula activa en el período actual.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final periodosAsync = ref.watch(periodosEvaluacionHijoProvider(hijo.periodoAcademicoId!));
    final periodoSeleccionado = ref.watch(periodoSeleccionadoHijoProvider(hijo.estudianteId));

    return Scaffold(
      appBar: AppBar(title: Text('Notas · ${hijo.nombres}')),
      body: periodosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('No se pudieron cargar los trimestres: $e')),
        data: (periodos) {
          if (periodos.isEmpty) {
            return const Center(child: Text('Todavía no hay trimestres configurados.'));
          }
          if (periodoSeleccionado == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(periodoSeleccionadoHijoProvider(hijo.estudianteId).notifier).state =
                  periodos.first.id;
            });
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: periodos.map((p) {
                      final activo = p.id == periodoSeleccionado;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(p.nombre),
                          selected: activo,
                          selectedColor: marca.withValues(alpha: isDark ? 0.28 : 0.15),
                          side: BorderSide(color: activo ? marca : Theme.of(context).dividerColor),
                          labelStyle: TextStyle(
                            color: activo ? marca : null,
                            fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
                          ),
                          onSelected: (_) => ref
                              .read(periodoSeleccionadoHijoProvider(hijo.estudianteId).notifier)
                              .state = p.id,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: periodoSeleccionado == null
                    ? const SizedBox.shrink()
                    : _BoletinDelHijo(matriculaId: hijo.matriculaId!, periodoEvaluacionId: periodoSeleccionado),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BoletinDelHijo extends ConsumerWidget {
  const _BoletinDelHijo({required this.matriculaId, required this.periodoEvaluacionId});

  final int matriculaId;
  final int periodoEvaluacionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boletinAsync = ref.watch(boletinHijoProvider((matriculaId, periodoEvaluacionId)));

    return boletinAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar el boletín: $e')),
      data: (boletin) => BoletinView(boletin: boletin),
    );
  }
}