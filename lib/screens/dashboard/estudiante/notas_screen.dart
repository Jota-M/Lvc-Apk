import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/notas_provider.dart';
import '../../../widgets/boletin_view.dart';
import 'widgets/estudiante_module_ui.dart';

class NotasScreen extends ConsumerWidget {
  const NotasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final accentIcon = p.isDark ? p.accent : p.accentDark;
    final periodosAsync = ref.watch(periodosEvaluacionProvider);
    final periodoSeleccionado = ref.watch(periodoSeleccionadoProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Mis Notas',
                subtitulo: 'Calificaciones y boletín',
                actions: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: Icon(Icons.refresh_rounded, color: accentIcon),
                    onPressed: () {
                      ref.invalidate(periodosEvaluacionProvider);
                      ref.invalidate(boletinProvider);
                    },
                  ),
                ],
              ),
              Expanded(
                child: periodosAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => RefreshIndicator(
                    color: p.accent,
                    onRefresh: () async =>
                        ref.invalidate(periodosEvaluacionProvider),
                    child: EstudiantePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudieron cargar los trimestres.\n$e',
                      onRetry: () => ref.invalidate(periodosEvaluacionProvider),
                    ),
                  ),
                  data: (periodos) {
                    if (periodos.isEmpty) {
                      return RefreshIndicator(
                        color: p.accent,
                        onRefresh: () async =>
                            ref.invalidate(periodosEvaluacionProvider),
                        child: const EstudiantePullToRefreshState(
                          icon: Icons.calendar_today_outlined,
                          mensaje: 'Todavía no hay trimestres configurados.',
                        ),
                      );
                    }
                    if (periodoSeleccionado == null) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        ref.read(periodoSeleccionadoProvider.notifier).state =
                            periodos.first.id;
                      });
                    }

                    return Column(
                      children: [
                        SizedBox(
                          height: 48,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            itemCount: periodos.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final periodo = periodos[i];
                              final activo = periodo.id == periodoSeleccionado;
                              return PadreFilterPill(
                                label: periodo.nombre,
                                selected: activo,
                                onTap: () => ref
                                    .read(periodoSeleccionadoProvider.notifier)
                                    .state = periodo.id,
                              );
                            },
                          ),
                        ),
                        const Expanded(child: _BoletinDelPeriodo()),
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

class _BoletinDelPeriodo extends ConsumerWidget {
  const _BoletinDelPeriodo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final boletinAsync = ref.watch(boletinProvider);

    return RefreshIndicator(
      color: p.accent,
      onRefresh: () async => ref.invalidate(boletinProvider),
      child: boletinAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
        error: (e, _) => EstudiantePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'Error al cargar el boletín.\n$e',
          onRetry: () => ref.invalidate(boletinProvider),
        ),
        data: (boletin) => BoletinView(boletin: boletin),
      ),
    );
  }
}
