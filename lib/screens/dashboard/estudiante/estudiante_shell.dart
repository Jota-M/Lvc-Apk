import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/estudiante_provider.dart';
import '../../../widgets/carrusel_colegio.dart';
import '../../../widgets/confirmar_logout_dialog.dart';
import '../../../widgets/institucion_header.dart';
import '../../../widgets/modulo_card.dart';
import '../configuracion_screen.dart';
import 'notas_screen.dart';
import 'asistencia_screen.dart';
import 'horario_screen.dart';
import 'materias_screen.dart';
import 'materiales_hub_screen.dart';
import 'tareas_screen.dart';

/// Hub del estudiante — header institucional, saludo dinámico, carrusel
/// de fotos del colegio y grid de módulos con acento de color por card.
/// Sigue el mismo formato y estilo que DocenteShell y PadreShell.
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
            // Franja de acento superior, igual a la del header web, Padre y Docente.
            Container(height: 3, color: const Color(0xFF0288D1)),
            Expanded(
              child: AppBar(
                titleSpacing: 12,
                title: const InstitucionHeader(),
                actions: [
                  _CircleIconButton(
                    icon: themeMode == ThemeMode.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                  const SizedBox(width: 6),
                  _CircleIconButton(
                    icon: Icons.manage_accounts_outlined,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ConfiguracionScreen()),
                    ),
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
          const SizedBox(height: 24),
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
                child: Text('Tus módulos', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              Text(
                'Tu vida escolar\nen un solo lugar.',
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
            crossAxisSpacing: 13,
            mainAxisSpacing: 13,
            childAspectRatio: 1.14,
            children: [
              ModuloCard(
                icon: Icons.assignment_rounded,
                label: 'Tareas',
                subtitle: 'Revisa y entrega',
                color: const Color(0xFFB25CE5),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TareasScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.star_rounded,
                label: 'Calificaciones',
                subtitle: 'Notas y boletín',
                color: const Color(0xFFF4B400),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotasScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.fact_check_rounded,
                label: 'Asistencia',
                subtitle: 'Registro diario',
                color: const Color(0xFF34C77B),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AsistenciaScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.calendar_month_rounded,
                label: 'Horario',
                subtitle: 'Tus clases de hoy',
                color: const Color(0xFF3B9CFF),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HorarioScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.menu_book_rounded,
                label: 'Materias',
                subtitle: 'Cursos y temario',
                color: const Color(0xFF00ACC1),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MateriasScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.folder_outlined,
                label: 'Materiales',
                subtitle: 'Recursos y archivos',
                color: const Color(0xFFF97316),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MaterialesHubScreen()),
                ),
              ),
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

/// Botón redondo para acciones del AppBar (tema / configuración / logout).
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

/// "Hola, [nombre] 👋" + curso/grado + avatar a la derecha. Mismo patrón
/// visual que el _SaludoHeader de DocenteShell y PadreShell.
class _SaludoHeader extends StatelessWidget {
  const _SaludoHeader({required this.perfil});

  final dynamic perfil; // EstudiantePerfil

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final primerNombre = (perfil.nombres as String).split(' ').first;
    final cursoInfo = [perfil.gradoNombre, perfil.paraleloNombre]
        .where((e) => e != null && (e as String).isNotEmpty)
        .join(' - ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, $primerNombre 👋',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.school_outlined, size: 15, color: primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      cursoInfo.isNotEmpty ? cursoInfo : 'Estudiante',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                  ),
                ],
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
              backgroundImage: perfil.fotoUrl != null && (perfil.fotoUrl as String).isNotEmpty
                  ? NetworkImage(perfil.fotoUrl!)
                  : null,
              child: perfil.fotoUrl == null || (perfil.fotoUrl as String).isEmpty
                  ? Text(
                      perfil.nombres.isNotEmpty ? perfil.nombres[0].toUpperCase() : '?',
                      style: TextStyle(color: primary, fontWeight: FontWeight.w800, fontSize: 16),
                    )
                  : null,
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
    return const Text('No se pudo cargar tu perfil de estudiante.');
  }
}