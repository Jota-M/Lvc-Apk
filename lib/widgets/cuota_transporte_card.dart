import 'package:flutter/material.dart';
import '../models/cuota_transporte.dart';

class CuotaTransporteCard extends StatelessWidget {
  const CuotaTransporteCard({super.key, required this.cuota});

  final CuotaTransporte cuota;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final estadoInfo = switch (cuota.estado) {
      'pagado' => (label: 'Pagado', color: Colors.green, icon: Icons.check_circle_outline),
      'pagado_parcial' => (label: 'Pago parcial', color: Colors.blue, icon: Icons.pie_chart_outline),
      'vencido' => (label: 'Vencido', color: Colors.redAccent, icon: Icons.error_outline),
      'cancelado' => (label: 'Cancelado', color: Colors.grey, icon: Icons.block),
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
                    'Transporte ${cuota.mesCorrespondiente}',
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
              'Bs ${cuota.montoFinal.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}