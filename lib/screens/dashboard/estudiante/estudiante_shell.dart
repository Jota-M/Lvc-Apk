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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 3),
        child: Column(
          children: [
            // Franja de acento superior, igual a la del header web y la de Padre.
            Container(height: 3, color: const Color(0xFF0288D1)),
            Expanded(
              child: AppBar(
                titleSpacing: 16,
                title: const _InstitucionHeader(),
                actions: [
                  _CircleIconButton(
                    icon: themeMode == ThemeMode.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                  const SizedBox(width: 8),
                  _CircleIconButton(
                    icon: Icons.logout_rounded,
                    onTap: () => ref.read(authProvider.notifier).logout(),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          perfilAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => const _PerfilNoDisponible(),
            data: (perfil) => _PerfilHeader(perfil: perfil),
          ),
          const SizedBox(height: 28),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 20,
                margin: const EdgeInsets.only(top: 3, right: 10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tus módulos',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Accede rápido a todo lo que necesitas.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ModuloTile(
            icon: Icons.menu_book_outlined,
            label: 'Mis materias',
            subtitle: 'Revisa tus materias y contenidos',
            color: theme.colorScheme.primary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MateriasScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.auto_stories_outlined,
            label: 'Materiales',
            subtitle: 'Consulta guías, PDFs y recursos',
            color: theme.colorScheme.primary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MaterialesHubScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.grade_outlined,
            label: 'Notas / Boletín',
            subtitle: 'Consulta tus calificaciones',
            color: theme.colorScheme.primary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotasScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.fact_check_outlined,
            label: 'Asistencia',
            subtitle: 'Controla tus asistencias',
            color: theme.colorScheme.primary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AsistenciaScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.calendar_month_outlined,
            label: 'Horario',
            subtitle: 'Mira tu horario de clases',
            color: theme.colorScheme.primary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HorarioScreen()),
            ),
          ),
          _ModuloTile(
            icon: Icons.assignment_outlined,
            label: 'Tareas',
            subtitle: 'Revisa tus tareas pendientes',
            color: theme.colorScheme.primary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TareasScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

/// Header del AppBar: escudo + "UNIDAD EDUCATIVA PARTICULAR · LA VOZ DE CRISTO".
/// Mismo estilo que PadreShell — azul de marca fijo, no theme.colorScheme.primary,
/// para que el texto se vea igual en claro y oscuro.
class _InstitucionHeader extends StatelessWidget {
  const _InstitucionHeader();

  static const _azulMarca = Color(0xFF0288D1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // TODO: confirma la ruta del escudo en tu pubspec.yaml (assets/images/).
        Image.asset(
          'assets/images/logo.png',
          width: 36,
          height: 36,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _azulMarca.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.shield_outlined, color: _azulMarca, size: 20),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              RichText(
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    color: theme.colorScheme.onSurface,
                  ),
                  children: const [
                    TextSpan(text: 'UNIDAD EDUCATIVA '),
                    TextSpan(text: 'PARTICULAR', style: TextStyle(color: _azulMarca)),
                  ],
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'LA VOZ DE CRISTO',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Botón redondo para acciones del AppBar (tema / logout).
class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(icon, size: 19, color: theme.colorScheme.onSurface.withValues(alpha: 0.85)),
        ),
      ),
    );
  }
}

/// Tarjeta de saludo con avatar, nombre completo y badge de grado.
class _PerfilHeader extends StatelessWidget {
  const _PerfilHeader({required this.perfil});

  final dynamic perfil; // EstudiantePerfil

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: primary.withValues(alpha: 0.15),
                backgroundImage: perfil.fotoUrl != null ? NetworkImage(perfil.fotoUrl!) : null,
                child: perfil.fotoUrl == null
                    ? Text(
                  perfil.nombres.isNotEmpty ? perfil.nombres[0].toUpperCase() : '?',
                  style: TextStyle(color: primary, fontWeight: FontWeight.w800, fontSize: 22),
                )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Hola, ${perfil.nombres.split(' ').first} 👋',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      perfil.nombreCompleto,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                    if (perfil.gradoNombre != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          [perfil.gradoNombre, perfil.paraleloNombre].where((e) => e != null).join(' - '),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.auto_awesome, size: 15, color: primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cada día es una nueva oportunidad para aprender algo increíble.',
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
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

/// Tile de módulo: icono en circulito de color, título, subtítulo,
/// chevron dentro de su propio botón circular.
class _ModuloTile extends StatelessWidget {
  const _ModuloTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activo = onTap != null;
    final tileColor = activo ? color : theme.colorScheme.onSurface.withValues(alpha: 0.4);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.22)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tileColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: tileColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (activo)
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.chevron_right_rounded, color: color, size: 20),
                  )
                else
                  const Chip(
                    label: Text('Próximamente', style: TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}