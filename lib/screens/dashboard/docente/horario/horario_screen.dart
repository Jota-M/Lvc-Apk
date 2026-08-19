// screens/dashboard/docente/horario/horario_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/horario_docente.dart';
import '../../../../providers/horario_docente_provider.dart';

/// Convierte "07:30:00" -> "07:30"
String _hora(String hhmmss) => hhmmss.length >= 5 ? hhmmss.substring(0, 5) : hhmmss;

/// Deriva un color a partir del hex de la materia (o gris si no hay).
Color _colorMateria(String? hex) {
  if (hex == null || hex.isEmpty) return Colors.blueGrey;
  final limpio = hex.replaceAll('#', '');
  final valor = int.tryParse(limpio.length == 6 ? 'FF$limpio' : limpio, radix: 16);
  return valor != null ? Color(valor) : Colors.blueGrey;
}

class HorarioScreen extends ConsumerWidget {
  const HorarioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final horarioAsync = ref.watch(horarioDocenteProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Horario')),
      body: horarioAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(horarioDocenteProvider),
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  e.toString().contains('404')
                      ? 'Todavía no hay un horario publicado para este período.'
                      : 'No se pudo cargar tu horario: $e',
                ),
              ),
            ],
          ),
        ),
        data: (resumen) {
          if (resumen.celdas.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(horarioDocenteProvider),
              child: ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Todavía no hay un horario publicado para este período.'),
                  ),
                ],
              ),
            );
          }
          return DefaultTabController(
            length: resumen.diasConClases.length,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      Icon(Icons.schedule, size: 16, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        '${resumen.totalHoras} horas de clase por semana',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: resumen.diasConClases.map((d) => Tab(text: diasSemana[d] ?? 'Día $d')).toList(),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: resumen.diasConClases.map((dia) => _DiaTab(dia: dia, resumen: resumen)).toList(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DiaTab extends StatelessWidget {
  const _DiaTab({required this.dia, required this.resumen});
  final int dia;
  final HorarioDocenteResumen resumen;

  @override
  Widget build(BuildContext context) {
    final celdasDelDia = resumen.celdas.where((c) => c.diaSemana == dia).toList()
      ..sort((a, b) => a.bloqueNumero.compareTo(b.bloqueNumero));

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: celdasDelDia.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) => _CeldaTile(celda: celdasDelDia[i]),
    );
  }
}

class _CeldaTile extends StatelessWidget {
  const _CeldaTile({required this.celda});
  final CeldaHorario celda;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorMateria(celda.materiaColor);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        color: color.withValues(alpha: 0.06),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 66,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_hora(celda.horaInicio), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                Text(_hora(celda.horaFin), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(celda.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                Text(celda.bloqueNombre, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          if (celda.aula != null && celda.aula!.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.room_outlined, size: 12, color: color),
                  const SizedBox(width: 3),
                  Text(celda.aula!, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}