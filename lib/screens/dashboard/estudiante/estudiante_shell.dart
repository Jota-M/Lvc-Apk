import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/estudiante_provider.dart';
import '../../../providers/galeria_provider.dart';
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
                titleSpacing: 16,
                title: const _InstitucionHeader(),
                actions: [
                  _CircleIconButton(
                    icon: themeMode == ThemeMode.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                  const SizedBox(width: 8),
                  _CircleIconButton(
                    icon: Icons.manage_accounts_outlined,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ConfiguracionScreen()),
                    ),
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
            error: (_, _) => const _PerfilNoDisponible(),
            data: (perfil) => _SaludoHeader(perfil: perfil),
          ),
          const SizedBox(height: 16),
          const _CarruselColegio(),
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
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              _ModuloCard(
                icon: Icons.assignment_rounded,
                label: 'Tareas',
                subtitle: 'Revisa y entrega',
                color: const Color(0xFFB25CE5),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TareasScreen()),
                ),
              ),
              _ModuloCard(
                icon: Icons.star_rounded,
                label: 'Calificaciones',
                subtitle: 'Notas y boletín',
                color: const Color(0xFFF4B400),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotasScreen()),
                ),
              ),
              _ModuloCard(
                icon: Icons.fact_check_rounded,
                label: 'Asistencia',
                subtitle: 'Registro diario',
                color: const Color(0xFF34C77B),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AsistenciaScreen()),
                ),
              ),
              _ModuloCard(
                icon: Icons.calendar_month_rounded,
                label: 'Horario',
                subtitle: 'Tus clases de hoy',
                color: const Color(0xFF3B9CFF),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HorarioScreen()),
                ),
              ),
              _ModuloCard(
                icon: Icons.menu_book_rounded,
                label: 'Materias',
                subtitle: 'Cursos y temario',
                color: const Color(0xFF00ACC1),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MateriasScreen()),
                ),
              ),
              _ModuloCard(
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

/// Header del AppBar: escudo + "UNIDAD EDUCATIVA PARTICULAR · LA VOZ DE CRISTO".
/// Mismo estilo que PadreShell y DocenteShell — azul de marca fijo, no
/// theme.colorScheme.primary, para que el texto se vea igual en claro y oscuro.
class _InstitucionHeader extends StatelessWidget {
  const _InstitucionHeader();

  static const _azulMarca = Color(0xFF0288D1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: 36,
          height: 36,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Container(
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

/// Carrusel de fotos institucionales del home — GET /galeria/vigentes.
/// Mismo componente y lógica que PadreShell y DocenteShell.
/// Si no hay fotos vigentes o falla la carga, no ocupa espacio.
class _CarruselColegio extends ConsumerStatefulWidget {
  const _CarruselColegio();

  @override
  ConsumerState<_CarruselColegio> createState() => _CarruselColegioState();
}

class _CarruselColegioState extends ConsumerState<_CarruselColegio> {
  final _controller = PageController();
  int _pagina = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final fotosAsync = ref.watch(galeriaVigentesProvider);

    return fotosAsync.when(
      loading: () => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 150,
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          child: const Center(child: CircularProgressIndicator()),
        ),
      ),
      // Contenido decorativo: si falla o no hay fotos, no ocupa espacio.
      error: (_, _) => const SizedBox.shrink(),
      data: (fotos) {
        if (fotos.isEmpty) return const SizedBox.shrink();

        return Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 150,
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _pagina = i),
                  itemCount: fotos.length,
                  itemBuilder: (context, i) {
                    final foto = fotos[i];
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          foto.imagenUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                              child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                            );
                          },
                          errorBuilder: (_, _, _) => Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [primary.withValues(alpha: 0.85), primary.withValues(alpha: 0.4)],
                              ),
                            ),
                            child: Icon(
                              Icons.photo_outlined,
                              color: theme.colorScheme.onPrimary.withValues(alpha: 0.5),
                              size: 32,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 22, 14, 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
                              ),
                            ),
                            child: Text(
                              foto.titulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (fotos.length > 1) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(fotos.length, (i) {
                  final activo = i == _pagina;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: activo ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: activo ? primary : theme.colorScheme.onSurface.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Card de módulo del grid: icono con chip de color, título, subtítulo
/// y flecha inferior. Mismo patrón que _ModuloCard de PadreShell y DocenteShell.
class _ModuloCard extends StatelessWidget {
  const _ModuloCard({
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
    final fg = activo ? color : theme.colorScheme.onSurface.withValues(alpha: 0.35);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: fg, size: 18),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, size: 16, color: fg),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}