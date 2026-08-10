import 'package:flutter/material.dart';
import '../models/mensualidad.dart';

/// Header de la pantalla de mensualidades: banner de urgencia (si hay
/// vencidas), tiles de "próxima mensualidad" / "total pagado" y barra
/// de progreso anual. Calcado del diseño "Estado de Pagos" acordado.
class EstadoPagosHeader extends StatelessWidget {
  const EstadoPagosHeader({super.key, required this.mensualidades});

  final List<Mensualidad> mensualidades;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vencidas = mensualidades.where((m) => m.estado == 'vencido').toList();
    final pagadas = mensualidades.where((m) => m.estado == 'pagado').toList();
    final pendientesFuturas = mensualidades.where((m) => m.estado == 'pendiente').toList()
      ..sort((a, b) => a.fechaVencimiento.compareTo(b.fechaVencimiento));

    final totalVencido = vencidas.fold<double>(0, (s, m) => s + m.montoFinal);
    final proxima = pendientesFuturas.isNotEmpty ? pendientesFuturas.first : null;
    final anio = mensualidades.isNotEmpty ? mensualidades.first.fechaVencimiento.year : DateTime.now().year;
    final totalCuotas = mensualidades.where((m) => m.estado != 'anulado').length;
    final progreso = totalCuotas == 0 ? 0.0 : pagadas.length / totalCuotas;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (vencidas.isNotEmpty)
            _BannerUrgente(totalVencido: totalVencido, cantidad: vencidas.length)
          else
            _BannerAlDia(),
          const SizedBox(height: 12),
          Row(
            children: [
              if (proxima != null)
                Expanded(
                  child: _InfoTile(
                    icon: Icons.event_outlined,
                    color: theme.colorScheme.primary,
                    label: 'Próxima mensualidad',
                    valor: proxima.mesCorrespondiente,
                    detalle: 'Vence ${_formatFecha(proxima.fechaVencimiento)}',
                  ),
                ),
              if (proxima != null) const SizedBox(width: 10),
              Expanded(
                child: _InfoTile(
                  icon: Icons.trending_up,
                  color: Colors.green,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bs ${totalVencido.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Colors.redAccent),
                ),
                Text(
                  'Mensualidades vencidas',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.redAccent.withValues(alpha: 0.9)),
                ),
                Text(
                  '$cantidad ${cantidad == 1 ? 'mes vencido' : 'meses vencidos'} sin pagar',
                  style: TextStyle(fontSize: 11.5, color: Colors.redAccent.withValues(alpha: 0.75)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.redAccent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('URGENTE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _BannerAlDia extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 24),
          SizedBox(width: 10),
          Text('Estás al día con las mensualidades', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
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
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 10.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
          const SizedBox(height: 2),
          Text(valor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          Text(detalle, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
