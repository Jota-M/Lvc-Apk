import 'package:flutter/material.dart';
import '../models/mensualidad.dart';

/// Card de una mensualidad pagable (pendiente o vencida) con checkbox,
/// para elegir cuáles pagar juntas en un mismo QR. Mismo patrón que la
/// selección de "financiero/pagar" en la web: por defecto vienen
/// preseleccionadas las vencidas, pero el padre puede destildar la que
/// no le alcance ese mes y pagar solo el resto.
class MensualidadSeleccionableCard extends StatelessWidget {
  const MensualidadSeleccionableCard({
    super.key,
    required this.mensualidad,
    required this.seleccionada,
    required this.onToggle,
  });

  final Mensualidad mensualidad;
  final bool seleccionada;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final esVencido = mensualidad.estado == 'vencido';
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
                '${mensualidad.numeroCuota}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mensualidad ${mensualidad.mesCorrespondiente}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  Text(
                    esVencido
                        ? '⚠ Vencida · ${_formatFecha(mensualidad.fechaVencimiento)}'
                        : 'Vence: ${_formatFecha(mensualidad.fechaVencimiento)}',
                    style: TextStyle(fontSize: 11.5, color: colorAcento, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Text(
              'Bs ${mensualidad.montoFinal.toStringAsFixed(2)}',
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
