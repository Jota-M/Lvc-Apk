import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../providers/theme_provider.dart';
import '../providers/auth_provider.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  static const _navyBg = Color(0xFF0B1220);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);

    final bgColor = isDark ? _navyBg : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final mutedColor = isDark ? Colors.white54 : Colors.black45;

    return Drawer(
      backgroundColor: bgColor,
      child: SafeArea(
        child: Column(
          children: [
            // Header del drawer con logo + nombre institución
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    width: 44,
                    height: 44,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'LA VOZ DE CRISTO',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: mutedColor.withValues(alpha: 0.3), height: 1),

            // Contenido con las secciones (scrollable)
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _SectionHeader(label: 'PORTAL PADRES', color: mutedColor),
                  _DrawerItem(
                    icon: Icons.home_outlined,
                    label: 'Inicio',
                    textColor: textColor,
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerItem(
                    icon: Icons.calendar_today_outlined,
                    label: 'Horario',
                    textColor: textColor,
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerItem(
                    icon: Icons.bar_chart_outlined,
                    label: 'Tareas',
                    textColor: textColor,
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerItem(
                    icon: Icons.event_available_outlined,
                    label: 'Asistencia',
                    textColor: textColor,
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerItem(
                    icon: Icons.star_outline,
                    label: 'Calificaciones',
                    textColor: textColor,
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerItem(
                    icon: Icons.school_outlined,
                    label: 'Seguimiento Pedagógico',
                    textColor: textColor,
                    onTap: () => Navigator.pop(context),
                  ),

                  Divider(color: mutedColor.withValues(alpha: 0.2), height: 24),

                  _SectionHeader(label: 'FINANCIERO', color: mutedColor),
                  _DrawerItem(
                    icon: Icons.dashboard_outlined,
                    label: 'Estado de pagos',
                    textColor: textColor,
                    selected: true,
                    accentColor: colorScheme.secondary,
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerItem(
                    icon: Icons.credit_card_outlined,
                    label: 'Pagar Mensualidad',
                    textColor: textColor,
                    selected: true,
                    accentColor: colorScheme.secondary,
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerItem(
                    icon: Icons.receipt_long_outlined,
                    label: 'Historial de Pagos',
                    textColor: textColor,
                    onTap: () => Navigator.pop(context),
                  ),

                  Divider(color: mutedColor.withValues(alpha: 0.2), height: 24),

                  _SectionHeader(label: 'NOTIFICACIONES', color: mutedColor),
                  _DrawerItem(
                    icon: Icons.notifications_outlined,
                    label: 'Notificaciones',
                    textColor: textColor,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            Divider(color: mutedColor.withValues(alpha: 0.3), height: 1),

            // Footer: tema + cerrar sesión
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      themeMode == ThemeMode.dark
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      color: textColor,
                    ),
                    title: Text(
                      'Modo oscuro',
                      style: TextStyle(color: textColor),
                    ),
                    trailing: Switch(
                      value: themeMode == ThemeMode.dark,
                      activeThumbColor: colorScheme.primary,
                      onChanged: (_) =>
                          ref.read(themeModeProvider.notifier).toggle(),
                    ),
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.redAccent),
                    title: const Text(
                      'Cerrar sesión',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                    onTap: () => ref.read(authProvider.notifier).logout(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.textColor,
    required this.onTap,
    this.selected = false,
    this.accentColor,
  });

  final IconData icon;
  final String label;
  final Color textColor;
  final VoidCallback onTap;
  final bool selected;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final color = selected ? (accentColor ?? textColor) : textColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Material(
        color: selected
            ? (accentColor ?? Colors.blue).withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
