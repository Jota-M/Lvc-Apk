import 'package:flutter/material.dart';
import '../models/cuota_transporte.dart';
import 'selector_hijos_layout.dart';

/// Card de una cuota de transporte pagable (pendiente o vencida) con
/// checkbox, adaptada al diseño unificado del módulo de padres.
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
    final p = SelectorHijosPalette.of(context);
    final esVencido = cuota.estado == 'vencido';
    final colorAcento = esVencido ? const Color(0xFFEF4444) : p.accent;
    final badgeFg = colorAcento.computeLuminance() > 0.55
        ? const Color(0xFF0A0A0A)
        : Colors.white;
    final bgColor = seleccionada
        ? Color.alphaBlend(
            colorAcento.withValues(alpha: p.isDark ? 0.14 : 0.06),
            p.cardBg,
          )
        : p.cardBg;
    final borderColor = seleccionada
        ? colorAcento.withValues(alpha: 0.55)
        : (p.isDark
            ? Colors.white.withValues(alpha: 0.14)
            : p.accent.withValues(alpha: 0.12));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: p.isDark
                  ? Colors.black.withValues(alpha: 0.30)
                  : const Color(0xFF0288D1).withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: borderColor,
              width: seleccionada ? 1.5 : 1.0,
            ),
          ),
          child: InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
              child: Row(
                children: [
                  Checkbox(
                    value: seleccionada,
                    onChanged: (_) => onToggle(),
                    activeColor: colorAcento,
                    checkColor: badgeFg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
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
                      style: TextStyle(
                        color: badgeFg,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Transporte ${cuota.mesCorrespondiente}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: p.titleColor,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          esVencido
                              ? 'Vencida · ${_formatFecha(cuota.fechaVencimiento)}'
                              : 'Vence · ${_formatFecha(cuota.fechaVencimiento)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: esVencido
                                ? const Color(0xFFEF4444)
                                : p.subtitleColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Bs ${cuota.montoFinal.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: esVencido
                          ? const Color(0xFFEF4444)
                          : (p.isDark ? p.accent : p.accentDark),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
