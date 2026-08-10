import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/notas_provider.dart';
import '../../../widgets/boletin_view.dart';

class NotasScreen extends ConsumerWidget {
  const NotasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodosAsync = ref.watch(periodosEvaluacionProvider);
    final periodoSeleccionado = ref.watch(periodoSeleccionadoProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis Notas')),
      body: periodosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('No se pudieron cargar los trimestres: $e')),
        data: (periodos) {
          if (periodos.isEmpty) {
            return const Center(child: Text('Todavía no hay trimestres configurados.'));
          }
          if (periodoSeleccionado == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(periodoSeleccionadoProvider.notifier).state = periodos.first.id;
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
                          onSelected: (_) =>
                          ref.read(periodoSeleccionadoProvider.notifier).state = p.id,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(child: _BoletinDelPeriodo()),
            ],
          );
        },
      ),
    );
  }
}

class _BoletinDelPeriodo extends ConsumerWidget {
  const _BoletinDelPeriodo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boletinAsync = ref.watch(boletinProvider);

    return boletinAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar el boletín: $e')),
      data: (boletin) => BoletinView(boletin: boletin),
    );
  }
}