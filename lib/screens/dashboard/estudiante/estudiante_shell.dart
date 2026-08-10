import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/estudiante_provider.dart';
import 'notas_screen.dart';
import 'asistencia_screen.dart';
import 'horario_screen.dart';
import 'materias_screen.dart';
import 'materiales_hub_screen.dart';
import 'tareas_screen.dart';

class EstudianteShell extends ConsumerWidget {
  const EstudianteShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final perfilAsync = ref.watch(estudiantePerfilProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('LVC-Proyect · Estudiante'),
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
            loading: () => const Center(
              child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
            ),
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
            'El backend ya tiene estos datos listos — vamos a conectarlos pantalla por pantalla.',
            style: TextStyle(
              fontSize: 12.5,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 12),
          _ModuloTile(
            icon: Icons.menu_book_outlined,
            label: 'Mis materias',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MateriasScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.auto_stories_outlined,
            label: 'Materiales',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MaterialesHubScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.grade_outlined,
            label: 'Notas / Boletín',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotasScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.fact_check_outlined,
            label: 'Asistencia',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AsistenciaScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.calendar_month_outlined,
            label: 'Horario',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HorarioScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.assignment_outlined,
            label: 'Tareas',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TareasScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _PerfilHeader extends StatelessWidget {
  const _PerfilHeader({required this.perfil});

  final dynamic perfil; // EstudiantePerfil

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
              if (perfil.gradoNombre != null)
                Text(
                  [perfil.gradoNombre, perfil.paraleloNombre].where((e) => e != null).join(' - '),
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
    return const Text('No se pudo cargar tu perfil de estudiante.');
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