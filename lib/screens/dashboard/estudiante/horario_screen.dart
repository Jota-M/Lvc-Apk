import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/horario.dart';
import '../../../providers/horario_provider.dart';

/// Día de la semana seleccionado en la vista de Horario.
/// Se inicializa en null; la screen lo setea al día actual (o al primero
/// disponible) apenas llega la respuesta.
final _diaSeleccionadoProvider = StateProvider<int?>((ref) => null);

class HorarioScreen extends ConsumerWidget {
  const HorarioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final horarioAsync = ref.watch(horarioProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Horario')),
      body: horarioAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error al cargar el horario: $e')),
        data: (horario) {
          if (horario == null || horario.grilla.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.event_busy_outlined, size: 48, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      'El horario de tu curso todavía no fue publicado.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return _HorarioBody(horario: horario, marca: marca);
        },
      ),
    );
  }
}

class _HorarioBody extends ConsumerWidget {
  const _HorarioBody({required this.horario, required this.marca});
  final HorarioEstudiante horario;
  final Color marca;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diaSeleccionado = ref.watch(_diaSeleccionadoProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (diaSeleccionado == null) {
      final hoy = DateTime.now().weekday; // 1=Lunes ... 7=Domingo
      final diaInicial = horario.grilla.any((d) => d.diaNumero == hoy)
          ? hoy
          : horario.grilla.first.diaNumero;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(_diaSeleccionadoProvider.notifier).state = diaInicial;
      });
    }

    final diaActual = horario.grilla.firstWhere(
          (d) => d.diaNumero == diaSeleccionado,
      orElse: () => horario.grilla.first,
    );
    final bloquesOrdenados = [...diaActual.bloques]
      ..sort((a, b) => a.bloqueNumero.compareTo(b.bloqueNumero));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: horario.grilla.map((d) {
                final activo = d.diaNumero == diaSeleccionado;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_diaCorto(d.diaNombre)),
                    selected: activo,
                    selectedColor: marca.withValues(alpha: isDark ? 0.28 : 0.15),
                    side: BorderSide(color: activo ? marca : Theme.of(context).dividerColor),
                    labelStyle: TextStyle(
                      color: activo ? marca : null,
                      fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
                    ),
                    onSelected: (_) => ref.read(_diaSeleccionadoProvider.notifier).state = d.diaNumero,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: bloquesOrdenados.isEmpty
              ? const Center(child: Text('No tenés clases este día.'))
              : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bloquesOrdenados.length,
            itemBuilder: (context, i) => _BloqueCard(bloque: bloquesOrdenados[i]),
          ),
        ),
      ],
    );
  }

  String _diaCorto(String nombre) {
    if (nombre.length <= 4) return nombre;
    return nombre.substring(0, 3);
  }
}

class _BloqueCard extends StatelessWidget {
  const _BloqueCard({required this.bloque});
  final BloqueHorario bloque;

  Color _colorMateria() {
    if (bloque.esRecreo) return const Color(0xFF9CA3AF);
    if (bloque.materiaColor != null) {
      try {
        final hex = bloque.materiaColor!.replaceFirst('#', '');
        return Color(int.parse('FF$hex', radix: 16));
      } catch (_) {
        // color inválido, seguimos con el fallback
      }
    }
    return const Color(0xFF3B82F6);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorMateria();

    if (bloque.esRecreo) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2), style: BorderStyle.solid),
        ),
        child: Row(
          children: [
            Icon(Icons.free_breakfast_outlined, size: 18, color: color),
            const SizedBox(width: 10),
            Text(
              '${_fmt(bloque.horaInicio)} – ${_fmt(bloque.horaFin)} · ${bloque.bloqueNombre}',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(width: 5, decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)))),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 5),
                        Text(
                          '${_fmt(bloque.horaInicio)} – ${_fmt(bloque.horaFin)}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bloque.materiaNombre ?? bloque.bloqueNombre,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                    ),
                    if (bloque.docenteNombreCompleto.isNotEmpty || bloque.aula != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (bloque.docenteNombreCompleto.isNotEmpty) ...[
                            Icon(Icons.person_outline, size: 14, color: Colors.grey.shade500),
                            const SizedBox(width: 4),
                            Text(
                              bloque.docenteNombreCompleto,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                          if (bloque.docenteNombreCompleto.isNotEmpty && bloque.aula != null)
                            const SizedBox(width: 12),
                          if (bloque.aula != null) ...[
                            Icon(Icons.room_outlined, size: 14, color: Colors.grey.shade500),
                            const SizedBox(width: 4),
                            Text(bloque.aula!, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(String hora) => hora.length >= 5 ? hora.substring(0, 5) : hora;
}