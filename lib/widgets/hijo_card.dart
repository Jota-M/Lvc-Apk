import 'package:flutter/material.dart';
import '../models/hijo.dart';

class HijoCard extends StatelessWidget {
  const HijoCard({super.key, required this.hijo, required this.onTap, this.mostrarBadgesPago = true});

  final Hijo hijo;
  final VoidCallback onTap;

  /// Los badges "X al día" / "X pendientes" son específicos del módulo
  /// de Pagos — en selectores genéricos de otros módulos (Notas,
  /// Asistencia, Tareas) no aplican y solo confunden, así que se pueden
  /// apagar.
  final bool mostrarBadgesPago;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final tienePendientes = hijo.mensualidadesPendientes > 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: primary.withValues(alpha: 0.15),
                backgroundImage:
                hijo.fotoUrl != null ? NetworkImage(hijo.fotoUrl!) : null,
                child: hijo.fotoUrl == null
                    ? Text(
                  hijo.nombres.isNotEmpty ? hijo.nombres[0] : '?',
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hijo.nombreCompleto,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [hijo.grado, hijo.paralelo].where((e) => e != null && e.isNotEmpty).join(' - '),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    if (mostrarBadgesPago) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _Badge(
                            label: '${hijo.mensualidadesPagadas} al día',
                            color: Colors.green,
                          ),
                          const SizedBox(width: 8),
                          if (tienePendientes)
                            _Badge(
                              label: '${hijo.mensualidadesPendientes} pendiente${hijo.mensualidadesPendientes == 1 ? '' : 's'}',
                              color: Colors.redAccent,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}