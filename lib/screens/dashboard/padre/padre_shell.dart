import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/hijos_provider.dart';
import 'hijos_screen.dart';
import 'seleccionar_hijo_screen.dart';
import 'notas_screen.dart';

/// Hub del padre — mismo patrón que EstudianteShell y DocenteShell:
/// header + lista de tiles de módulos. Sin bottom nav (eso quedó
/// específico de la versión vieja de este shell y no lo usan los
/// otros roles, así que se saca para mantener un solo patrón de
/// navegación en toda la app).
class PadreShell extends ConsumerWidget {
  const PadreShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final hijosAsync = ref.watch(hijosProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('LVC-Proyect · Padre'),
        actions: [
          IconButton(
            icon: Icon(themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          hijosAsync.when(
            loading: () => const Center(
              child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
            ),
            error: (_, __) => const _HijosNoDisponible(),
            data: (hijos) => _HijosSummaryHeader(hijos: hijos),
          ),
          const SizedBox(height: 28),
          Text(
            'Tus módulos',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Seguí el pago y el progreso de tus hijos desde acá.',
            style: TextStyle(
              fontSize: 12.5,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 12),
          _ModuloTile(
            icon: Icons.payments_outlined,
            label: 'Pagos',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HijosScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.grade_outlined,
            label: 'Notas',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SeleccionarHijoScreen(
                  titulo: 'Notas',
                  destino: (hijo) => NotasScreen(hijo: hijo),
                ),
              ),
            ),
          ),
          const _ModuloTile(icon: Icons.fact_check_outlined, label: 'Asistencia'),
          const _ModuloTile(icon: Icons.assignment_outlined, label: 'Tareas'),
          const _ModuloTile(icon: Icons.notifications_outlined, label: 'Avisos'),
        ],
      ),
    );
  }
}

class _HijosSummaryHeader extends StatelessWidget {
  const _HijosSummaryHeader({required this.hijos});

  final List<dynamic> hijos; // List<Hijo>

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nombres = hijos.map((h) => h.nombreCompleto as String).join(', ');
    return Row(
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          child: Icon(Icons.family_restroom, color: theme.colorScheme.primary, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hijos.isEmpty
                    ? 'Sin hijos vinculados'
                    : hijos.length == 1
                    ? '1 hijo/a inscrito/a'
                    : '${hijos.length} hijos/as inscritos/as',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
              ),
              if (nombres.isNotEmpty)
                Text(
                  nombres,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HijosNoDisponible extends StatelessWidget {
  const _HijosNoDisponible();

  @override
  Widget build(BuildContext context) {
    return const Text('No se pudo cargar la lista de tus hijos.');
  }
}

class _ModuloTile extends StatelessWidget {
  const _ModuloTile({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activo = onTap != null;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: activo
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface.withValues(alpha: 0.5),
        ),
        title: Text(label),
        trailing: activo
            ? const Icon(Icons.chevron_right)
            : const Chip(label: Text('Próximamente', style: TextStyle(fontSize: 11))),
        onTap: onTap,
      ),
    );
  }
}