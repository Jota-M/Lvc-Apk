import 'package:flutter/material.dart';
import '../models/mensualidad.dart';

class MensualidadCard extends StatelessWidget {
  const MensualidadCard({super.key, required this.mensualidad, this.onTap});

  final Mensualidad mensualidad;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final estadoInfo = switch (mensualidad.estado) {
      'pagado' => (label: 'Pagado', color: Colors.green, icon: Icons.check_circle_outline),
      'vencido' => (label: 'Vencido', color: Colors.redAccent, icon: Icons.error_outline),
      'anulado' => (label: 'Anulado', color: Colors.grey, icon: Icons.block),
      _ => (label: 'Pendiente', color: Colors.orange, icon: Icons.schedule),
    };

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(estadoInfo.icon, size: 20, color: estadoInfo.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cuota ${mensualidad.numeroCuota} · ${mensualidad.mesCorrespondiente}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    Text(
                      estadoInfo.label,
                      style: TextStyle(fontSize: 12, color: estadoInfo.color, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Text(
                'Bs ${mensualidad.montoFinal.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}