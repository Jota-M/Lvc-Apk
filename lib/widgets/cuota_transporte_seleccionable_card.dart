import 'package:flutter/material.dart';
import '../models/cuota_transporte.dart';

/// Card de una cuota de transporte pagable (pendiente o vencida) con
/// checkbox. Mismo patrón que MensualidadSeleccionableCard, salvo que
/// el backend no manda un "número de cuota" para transporte — se usa
/// el índice dentro de la lista (ya viene ordenada por vencimiento).
class CuotaTransporteSeleccionableCard extends StatelessWidget {
  const CuotaTransporteSeleccionableCard({
    super.key,
    required this.cuota,
    required this.indice,
    required this.seleccionada,
    required this.onToggle,
  });

  final CuotaTransporte cuota;
  final int indice;
  final bool seleccionada;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final esVencido = cuota.estado == 'vencido';
    final colorAcento = esVencido ? Colors.redAccent : theme.colorScheme.primary;

    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: seleccionada
                ? colorAcento.withValues(alpha: 0.5)
                : theme.dividerColor.withValues(alpha: 0.25),
            width: seleccionada ? 1.4 : 1,
          ),
          color: seleccionada
              ? colorAcento.withValues(alpha: 0.06)
              : theme.colorScheme.surface,
        ),
        child: Row(
          children: [
            Checkbox(
              value: seleccionada,
              onChanged: (_) => onToggle(),
              activeColor: colorAcento,
            ),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colorAcento,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$indice',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transporte ${cuota.mesCorrespondiente}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  Text(
                    esVencido
                        ? '⚠ Vencida · ${_formatFecha(cuota.fechaVencimiento)}'
                        : 'Vence: ${_formatFecha(cuota.fechaVencimiento)}',
                    style: TextStyle(fontSize: 11.5, color: colorAcento, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Text(
              'Bs ${cuota.montoFinal.toStringAsFixed(2)}',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: colorAcento),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatFecha(DateTime f) {
    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    return '${f.day} ${meses[f.month - 1]} ${f.year}';
  }
}