import 'package:flutter/material.dart';
import '../models/mensualidad.dart';
import 'selector_hijos_layout.dart';

/// Header de la pantalla de mensualidades: banner de urgencia (si hay
/// vencidas) o estado al día, más tiles de "próxima mensualidad" / "total
/// pagado" adaptados a la paleta unificada (claro celeste / oscuro ámbar).
class EstadoPagosHeader extends StatelessWidget {
  const EstadoPagosHeader({super.key, required this.mensualidades});

  final List<Mensualidad> mensualidades;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final vencidas = mensualidades.where((m) => m.estado == 'vencido').toList();
    final pagadas = mensualidades.where((m) => m.estado == 'pagado').toList();
    final pendientesFuturas =
        mensualidades.where((m) => m.estado == 'pendiente').toList()
          ..sort((a, b) => a.fechaVencimiento.compareTo(b.fechaVencimiento));

    final totalVencido = vencidas.fold<double>(0, (s, m) => s + m.montoFinal);
    final proxima =
        pendientesFuturas.isNotEmpty ? pendientesFuturas.first : null;
    final anio = mensualidades.isNotEmpty
        ? mensualidades.first.fechaVencimiento.year
        : DateTime.now().year;
    final totalCuotas = mensualidades.where((m) => m.estado != 'anulado').length;
    final progreso = totalCuotas == 0 ? 0.0 : pagadas.length / totalCuotas;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (vencidas.isNotEmpty)
            _BannerUrgente(totalVencido: totalVencido, cantidad: vencidas.length)
          else
            const _BannerAlDia(),
          const SizedBox(height: 12),
          Row(
            children: [
              if (proxima != null)
                Expanded(
                  child: _InfoTile(
                    icon: Icons.event_outlined,
                    color: p.isDark ? p.accent : p.accentDark,
                    label: 'Próxima mensualidad',
                    valor: proxima.mesCorrespondiente,
                    detalle: 'Vence ${_formatFecha(proxima.fechaVencimiento)}',
                  ),
                ),
              if (proxima != null) const SizedBox(width: 10),
              Expanded(
                child: _InfoTile(
                  icon: Icons.trending_up_rounded,
                  color: const Color(0xFF10B981),
                  label: 'Total pagado $anio',
                  valor: '${pagadas.length} de $totalCuotas',
                  detalle: '${(progreso * 100).round()}%',
                ),
              ),
            ],
          ),
        ],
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

class _BannerUrgente extends StatelessWidget {
  const _BannerUrgente({required this.totalVencido, required this.cantidad});

  final double totalVencido;
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    const danger = Color(0xFFEF4444);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          danger.withValues(alpha: p.isDark ? 0.14 : 0.06),
          p.cardBg,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: danger.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : danger.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: danger.withValues(alpha: p.isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: danger,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bs ${totalVencido.toStringAsFixed(2)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 21,
                    color: danger,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Mensualidades vencidas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: p.titleColor,
                  ),
                ),
                Text(
                  '$cantidad ${cantidad == 1 ? 'mes vencido' : 'meses vencidos'} sin pagar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: p.subtitleColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: danger,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'URGENTE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerAlDia extends StatelessWidget {
  const _BannerAlDia();

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    const ok = Color(0xFF10B981);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          ok.withValues(alpha: p.isDark ? 0.14 : 0.06),
          p.cardBg,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ok.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.30)
                : ok.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: ok.withValues(alpha: p.isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: ok,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estás al día',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: p.titleColor,
                  ),
                ),
                Text(
                  'No tienes mensualidades vencidas.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.subtitleColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.valor,
    required this.detalle,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String valor;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: p.isDark
              ? Colors.white.withValues(alpha: 0.14)
              : p.accent.withValues(alpha: 0.14),
        ),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: p.isDark ? 0.20 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: p.subtitleColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: p.titleColor,
            ),
          ),
          Text(
            detalle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
