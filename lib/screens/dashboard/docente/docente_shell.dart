import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/docente_provider.dart';
import 'asistencia/asistencia_screen.dart';
import 'notas/notas_screen.dart';

class DocenteShell extends ConsumerWidget {
  const DocenteShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final perfilAsync = ref.watch(docentePerfilProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('LVC-Proyect · Docente'),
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
          perfilAsync.when(
            loading: () => const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            )),
            error: (_, __) => const _PerfilNoDisponible(),
            data: (perfil) => _PerfilHeader(perfil: perfil),
          ),
          const SizedBox(height: 28),
          Text(
            'Tus módulos',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Todavía estamos preparando el backend para estos módulos en tu cuenta.',
            style: TextStyle(
              fontSize: 12.5,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 12),
          _ModuloTile(
            icon: Icons.grade_outlined,
            label: 'Calificaciones',
            disponible: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotasScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.fact_check_outlined,
            label: 'Asistencia',
            disponible: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AsistenciaScreen()),
            ),
          ),
          const _ModuloTile(icon: Icons.calendar_month_outlined, label: 'Horario'),
          const _ModuloTile(icon: Icons.folder_outlined, label: 'Materiales'),
        ],
      ),
    );
  }
}

class _PerfilHeader extends StatelessWidget {
  const _PerfilHeader({required this.perfil});

  final dynamic perfil; // DocentePerfil — tipado dinámico para evitar import circular en este bloque

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          backgroundImage: perfil.fotoUrl != null ? NetworkImage(perfil.fotoUrl!) : null,
          child: perfil.fotoUrl == null
              ? Text(
            perfil.nombres.isNotEmpty ? perfil.nombres[0] : '?',
            style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w700, fontSize: 22),
          )
              : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(perfil.nombreCompleto, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
              if (perfil.especialidad != null)
                Text(
                  perfil.especialidad!,
                  style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PerfilNoDisponible extends StatelessWidget {
  const _PerfilNoDisponible();

  @override
  Widget build(BuildContext context) {
    return const Text('No se pudo cargar tu perfil de docente.');
  }
}

class _ModuloTile extends StatelessWidget {
  const _ModuloTile({
    required this.icon,
    required this.label,
    this.disponible = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool disponible;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: disponible
              ? theme.colorScheme.primary.withValues(alpha: 0.4)
              : theme.dividerColor.withValues(alpha: 0.3),
        ),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: disponible ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.5),
        ),
        title: Text(label),
        trailing: disponible
            ? Icon(Icons.chevron_right, color: theme.colorScheme.primary)
            : const Chip(label: Text('Próximamente', style: TextStyle(fontSize: 11))),
        onTap: disponible ? onTap : null,
      ),
    );
  }
}