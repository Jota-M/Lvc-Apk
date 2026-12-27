import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/docente_perfil.dart';
import '../../../providers/alertas_badge_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/docente_provider.dart';
import '../../../widgets/carrusel_colegio.dart';
import '../../../widgets/confirmar_logout_dialog.dart';
import '../../../widgets/institucion_header.dart';
import '../../../widgets/modulo_card.dart';
import '../../../widgets/notificacion_campana.dart';
import '../configuracion_screen.dart';
import '../padre/alertas_screen.dart';
import 'asistencia/asistencia_screen.dart';
import 'notas/notas_screen.dart';
import 'horario/horario_screen.dart';
import 'temario/temario_materias_screen.dart';
import 'tareas/docente_tareas_materias_screen.dart';
import 'materiales/docente_materiales_materias_screen.dart';
import 'estudiantes/mis_estudiantes_screen.dart';
import 'pdc/pdc_list_screen.dart';
import 'seguimiento/seguimiento_docente_screen.dart';
import 'widgets/proxima_clase_card.dart';

class DocenteShell extends ConsumerWidget {
  const DocenteShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final perfilAsync = ref.watch(docentePerfilProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 3),
        child: Column(
          children: [
            // Franja de acento superior adaptada al tema (celeste / ámbar).
            Container(height: 3, color: theme.colorScheme.primary),
            Expanded(
              child: AppBar(
                titleSpacing: 12,
                title: const InstitucionHeader(),
                actions: [
                  const NotificacionCampana(),
                  const SizedBox(width: 6),
                  _CircleIconButton(
                    icon: themeMode == ThemeMode.dark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                  const SizedBox(width: 6),
                  _CircleIconButton(
                    icon: Icons.logout_rounded,
                    onTap: () => confirmarYCerrarSesion(context, ref),
                  ),
                  const SizedBox(width: 12),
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
            error: (_, _) => const _PerfilNoDisponible(),
            data: (perfil) => _SaludoHeader(perfil: perfil),
          ),
          const SizedBox(height: 16),
          const CarruselColegio(),
          const SizedBox(height: 18),
          const ProximaClaseCard(),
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
              const Expanded(
                child: Text(
                  'Tus módulos',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
              Text(
                'Todo lo que\nnecesitas hoy.',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.3,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.45,
            children: [
              ModuloCard(
                icon: Icons.assignment_rounded,
                label: 'Tareas',
                subtitle: 'Asigna y revisa tareas',
                color: const Color(0xFFB25CE5),
                badgeText: 'Actividades',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DocenteTareasMateriasScreen(),
                  ),
                ),
              ),
              ModuloCard(
                icon: Icons.grade_rounded,
                label: 'Calificaciones',
                subtitle: 'Notas y dimensiones',
                color: isDark
                    ? const Color(0xFFFACC15)
                    : const Color(0xFFF4B400),
                badgeText: 'Notas',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotasScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.fact_check_rounded,
                label: 'Asistencia',
                subtitle: 'Toma la asistencia',
                color: const Color(0xFF22C55E),
                badgeText: 'Diario',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AsistenciaScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.calendar_month_rounded,
                label: 'Horario',
                subtitle: 'Tus clases de hoy',
                color: const Color(0xFF3B9CFF),
                badgeText: 'Clases',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HorarioScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.auto_stories_rounded,
                label: 'Temario',
                subtitle: 'Contenido del curso',
                color: const Color(0xFF6366F1),
                badgeText: 'Plan',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TemarioMateriasScreen(),
                  ),
                ),
              ),
              ModuloCard(
                icon: Icons.folder_outlined,
                label: 'Materiales',
                subtitle: 'Recursos y archivos',
                color: const Color(0xFFF97316),
                badgeText: 'Recursos',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DocenteMaterialesMateriasScreen(),
                  ),
                ),
              ),
              ModuloCard(
                icon: Icons.groups_rounded,
                label: 'Mis Estudiantes',
                subtitle: 'Alumnos y tutores',
                color: const Color(0xFF00ACC1),
                badgeText: 'Cursos',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MisEstudiantesScreen(),
                  ),
                ),
              ),
              ModuloCard(
                icon: Icons.psychology_rounded,
                label: 'Seguimiento',
                subtitle: 'Observaciones y conducta',
                color: const Color(0xFF8B5CF6),
                badgeText: 'Conducta',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SeguimientoDocenteScreen(),
                  ),
                ),
              ),
              ModuloCard(
                icon: Icons.auto_awesome_rounded,
                label: 'PDC',
                subtitle: 'Plan curricular con IA',
                color: const Color(0xFFEC4899),
                badgeText: 'Plan IA',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PdcListScreen(),
                  ),
                ),
              ),
              const _AvisosModuloCard(),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              '© 2026 U.E. LVC · Versión 2.1.0',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
              ),
            ),
          ),
        ],
      ),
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
          child: Icon(
            icon,
            size: 19,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

/// Saludo dinámico por hora del día + "Hola, [nombre]" + chip pill de
/// especialidad + avatar a la derecha. Mismo patrón visual que PadreShell.
class _SaludoHeader extends StatelessWidget {
  const _SaludoHeader({required this.perfil});

  final DocentePerfil perfil;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final hour = DateTime.now().hour;
    final saludoHora = hour < 12
        ? 'Buenos días 👋'
        : (hour < 19 ? 'Buenas tardes 👋' : 'Buenas noches 👋');

    final nombreLimpio = perfil.nombres.trim();
    final primerNombre = nombreLimpio.isNotEmpty
        ? nombreLimpio.split(RegExp(r'\s+')).first
        : 'Docente';
    final inicial = nombreLimpio.isNotEmpty ? nombreLimpio[0].toUpperCase() : '?';
    final fotoValida =
        perfil.fotoUrl != null && perfil.fotoUrl!.trim().isNotEmpty;
    final especialidadTexto =
        (perfil.especialidad != null && perfil.especialidad!.trim().isNotEmpty)
            ? perfil.especialidad!.trim()
            : 'Docente';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    saludoHora,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.60),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Hola, $primerNombre',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 19,
                      height: 1.2,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Tooltip(
              message: 'Mi cuenta y configuración',
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ConfiguracionScreen()),
                ),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: primary.withValues(alpha: 0.15),
                  backgroundImage:
                      fotoValida ? NetworkImage(perfil.fotoUrl!) : null,
                  child: !fotoValida
                      ? Text(
                          inicial,
                          style: TextStyle(
                            color: primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: primary.withValues(alpha: 0.16),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.school_outlined, size: 14, color: primary),
                const SizedBox(width: 5),
                Text(
                  especialidadTexto,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
              ],
            ),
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

/// Card de "Avisos" en el grid de módulos — mismo estilo que en PadreShell.
/// El contador viene de alertasBadgeProvider.
class _AvisosModuloCard extends ConsumerWidget {
  const _AvisosModuloCard();

  static const _color = Color(0xFFFF6B6B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badge = ref.watch(alertasBadgeProvider);
    final hayNuevos = badge.total > 0;

    return ModuloCard(
      icon: hayNuevos
          ? Icons.notifications_active_rounded
          : Icons.campaign_rounded,
      label: 'Avisos',
      subtitle: 'Comunicados del colegio',
      color: _color,
      badgeText: hayNuevos
          ? '${badge.total} ${badge.total == 1 ? 'nuevo' : 'nuevos'}'
          : 'Al día',
      badgeColor: hayNuevos
          ? const Color(0xFFDC2626)
          : const Color(0xFF16A34A),
      style: ModuloCardStyle.obsidian,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AlertasScreen()),
      ),
    );
  }
}