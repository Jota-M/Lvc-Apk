import 'package:flutter/material.dart';
import '../models/mensualidad.dart';

class DeudaSummaryCard extends StatelessWidget {
  const DeudaSummaryCard({
    super.key,
    required this.mensualidades,
    required this.onPagarTodo,
    required this.cargando,
  });

  final List<Mensualidad> mensualidades;
  final VoidCallback onPagarTodo;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pendientes = mensualidades
        .where((m) => m.estado == 'pendiente' || m.estado == 'vencido')
        .toList();
    final total = pendientes.fold<double>(0, (sum, m) => sum + m.montoFinal);
    final alDia = pendientes.isEmpty;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.15),
            theme.colorScheme.secondary.withValues(alpha: 0.10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (alDia) ...[
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 22),
                const SizedBox(width: 8),
                const Text('Estás al día', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ],
            ),
          ] else ...[
            Text(
              'Debés',
              style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
            ),
            const SizedBox(height: 2),
            Text(
              'Bs ${total.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              '${pendientes.length} mensualidad${pendientes.length == 1 ? '' : 'es'} pendiente${pendientes.length == 1 ? '' : 's'}',
              style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: cargando ? null : onPagarTodo,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                child: cargando
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                )
                    : Text(pendientes.length == 1 ? 'Pagar' : 'Pagar todo'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}