import 'package:flutter/material.dart';
import '../models/mensualidad.dart';
import 'selector_hijos_layout.dart';

class MensualidadCard extends StatelessWidget {
  const MensualidadCard({super.key, required this.mensualidad, this.onTap});

  final Mensualidad mensualidad;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    final estadoInfo = switch (mensualidad.estado) {
      'pagado' => (
          label: 'Pagado',
          color: const Color(0xFF10B981),
          icon: Icons.check_circle_rounded,
        ),
      'vencido' => (
          label: 'Vencido',
          color: const Color(0xFFEF4444),
          icon: Icons.error_outline_rounded,
        ),
      'anulado' => (
          label: 'Anulado',
          color: Colors.grey,
          icon: Icons.block_rounded,
        ),
      _ => (
          label: 'Pendiente',
          color: const Color(0xFFF59E0B),
          icon: Icons.schedule_rounded,
        ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: p.isDark
                  ? Colors.black.withValues(alpha: 0.28)
                  : const Color(0xFF0288D1).withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: p.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: p.isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : p.accent.withValues(alpha: 0.12),
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: estadoInfo.color.withValues(
                        alpha: p.isDark ? 0.20 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      estadoInfo.icon,
                      size: 19,
                      color: estadoInfo.color,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cuota ${mensualidad.numeroCuota} · ${mensualidad.mesCorrespondiente}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: p.titleColor,
                          ),
                        ),
                        Text(
                          estadoInfo.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: estadoInfo.color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Bs ${mensualidad.montoFinal.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: p.titleColor,
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: p.subtitleColor.withValues(alpha: 0.6),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
