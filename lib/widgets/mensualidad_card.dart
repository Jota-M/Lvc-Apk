import 'package:flutter/material.dart';
import '../models/mensualidad.dart';

class MensualidadCard extends StatelessWidget {
  const MensualidadCard({super.key, required this.mensualidad, required this.onPagar});

  final Mensualidad mensualidad;
  final VoidCallback onPagar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final puedePagar = mensualidad.estado == 'pendiente' || mensualidad.estado == 'vencido';

    final estadoInfo = switch (mensualidad.estado) {
      'pagado' => (label: 'Pagado', color: Colors.green),
      'vencido' => (label: 'Vencido', color: Colors.redAccent),
      'anulado' => (label: 'Anulado', color: Colors.grey),
      _ => (label: 'Pendiente', color: Colors.orange),
    };

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cuota ${mensualidad.numeroCuota} · ${mensualidad.mesCorrespondiente}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bs ${mensualidad.montoFinal.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: estadoInfo.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      estadoInfo.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: estadoInfo.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (puedePagar)
              FilledButton(
                onPressed: onPagar,
                child: Text(mensualidad.tieneQrActivo ? 'Ver QR' : 'Pagar'),
              ),
          ],
        ),
      ),
    );
  }
}