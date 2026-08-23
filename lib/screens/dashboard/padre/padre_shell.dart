import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/hijos_provider.dart';
import '../../../providers/alertas_badge_provider.dart';
import '../../../widgets/notificacion_campana.dart';
import 'pagos_screen.dart';
import 'seleccionar_hijo_screen.dart';
import 'notas_screen.dart';
import 'asistencia_screen.dart';
import 'tareas_screen.dart';
import 'alertas_screen.dart';

/// Hub del padre — header institucional, saludo, carrusel de fotos del
/// colegio y grid de módulos con acento de color por card.
class PadreShell extends ConsumerWidget {
  const PadreShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final hijosAsync = ref.watch(hijosProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 3),
        child: Column(
          children: [
            // Franja de acento superior, igual a la del header web.
            Container(height: 3, color: const Color(0xFF0288D1)),
            Expanded(
              child: AppBar(
                titleSpacing: 16,
                title: const _InstitucionHeader(),
                actions: [
                  const NotificacionCampana(),
                  const SizedBox(width: 8),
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
          hijosAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => const _HijosNoDisponible(),
            data: (hijos) => _SaludoHeader(hijos: hijos),
          ),
          const SizedBox(height: 16),
          // TODO: reemplaza esta lista estática por el endpoint de fotos
          // institucionales cuando esté listo (ej. GET /padre/galeria).
          const _CarruselColegio(
            items: [
              _CarruselItem(imagen: 'assets/images/carrusel/acto_civico.jpg', titulo: 'Acto Cívico'),
              _CarruselItem(imagen: 'assets/images/carrusel/feria_ciencias.jpg', titulo: 'Feria de Ciencias'),
              _CarruselItem(imagen: 'assets/images/carrusel/graduacion.jpg', titulo: 'Graduación 2025'),
            ],
          ),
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
                'Seguí el progreso\nde tus hijos.',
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
                icon: Icons.credit_card_rounded,
                label: 'Pagos',
                subtitle: 'Cuotas y QR',
                color: const Color(0xFFF4B400),
                // TODO: conectar con el conteo real de cuotas pendientes.
                badgeCount: 4,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PagosScreen()),
                ),
              ),
              _ModuloCard(
                icon: Icons.star_rounded,
                label: 'Notas',
                subtitle: 'Calificaciones',
                color: const Color(0xFF34C77B),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SeleccionarHijoScreen(
                      titulo: 'Notas',
                      destino: (hijo) => NotasScreen(hijo: hijo),
                    ),
                  ),
                ),
              ),
              _ModuloCard(
                icon: Icons.calendar_month_rounded,
                label: 'Asistencia',
                subtitle: 'Registro diario',
                color: const Color(0xFF3B9CFF),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SeleccionarHijoScreen(
                      titulo: 'Asistencia',
                      destino: (hijo) => AsistenciaScreen(hijo: hijo),
                    ),
                  ),
                ),
              ),
              _ModuloCard(
                icon: Icons.assignment_rounded,
                label: 'Tareas',
                subtitle: 'Pendientes',
                color: const Color(0xFFB25CE5),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SeleccionarHijoScreen(
                      titulo: 'Tareas',
                      destino: (hijo) => TareasScreen(hijo: hijo),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const _AvisosRow(),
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
class _InstitucionHeader extends StatelessWidget {
  const _InstitucionHeader();

  // Azul de marca fijo (mismo tono que la franja superior y el sitio web),
  // no theme.colorScheme.primary — así el texto queda igual en claro y oscuro.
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

/// "Hola, [nombre] 👋" + nombre del hijo + avatar del padre a la derecha.
class _SaludoHeader extends StatelessWidget {
  const _SaludoHeader({required this.hijos});

  final List<dynamic> hijos; // List<Hijo>

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final nombres = hijos.map((h) => h.nombreCompleto as String).join(', ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TODO: reemplaza "María" por el nombre real del padre/madre logueado.
              const Text(
                'Hola 👋',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.person_outline_rounded, size: 15, color: primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      nombres.isNotEmpty ? nombres : 'Sin hijos vinculados',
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
        CircleAvatar(
          radius: 22,
          backgroundColor: primary.withValues(alpha: 0.15),
          child: Icon(Icons.person_rounded, color: primary, size: 22),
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

class _CarruselItem {
  const _CarruselItem({required this.imagen, required this.titulo});
  final String imagen;
  final String titulo;
}

/// Carrusel de fotos institucionales con caption superpuesto y dots.
class _CarruselColegio extends StatefulWidget {
  const _CarruselColegio({required this.items});
  final List<_CarruselItem> items;

  @override
  State<_CarruselColegio> createState() => _CarruselColegioState();
}

class _CarruselColegioState extends State<_CarruselColegio> {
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

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 150,
            child: PageView.builder(
              controller: _controller,
              onPageChanged: (i) => setState(() => _pagina = i),
              itemCount: widget.items.length,
              itemBuilder: (context, i) {
                final item = widget.items[i];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      item.imagen,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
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
                          item.titulo,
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
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.items.length, (i) {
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
    );
  }
}

/// Card de módulo del grid: icono con chip de color, badge opcional,
/// título, subtítulo y flecha inferior.
class _ModuloCard extends StatelessWidget {
  const _ModuloCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    this.badgeCount,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final int? badgeCount;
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  if (badgeCount != null && badgeCount! > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onError,
                        ),
                      ),
                    ),
                ],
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

/// Fila ancha para "Avisos" institucionales. El contador viene de
/// alertasBadgeProvider, que hace polling propio pausado en background,
/// así que esta fila no necesita manejar su propio timer.
/// El riesgo académico (ML) no está incluido — sigue en reconstrucción.
/// Fila ancha para "Avisos" institucionales. El contador viene de
/// alertasBadgeProvider, que hace polling propio pausado en background,
/// así que esta fila no necesita manejar su propio timer.
/// El riesgo académico (ML) no está incluido — sigue en reconstrucción.
class _AvisosRow extends ConsumerWidget {
  const _AvisosRow();

  // Mismo criterio que _ModuloCard: color fijo por módulo (acá coral, para
  // no repetir el dorado/verde/azul/violeta de Pagos/Notas/Asistencia/
  // Tareas), no condicionado a si hay avisos sin leer o no.
  static const _color = Color(0xFFFF6B6B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final badge = ref.watch(alertasBadgeProvider);
    final hayAlertas = badge.total > 0;

    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AlertasScreen()),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  hayAlertas ? Icons.notifications_active_rounded : Icons.notifications_outlined,
                  color: _color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Avisos', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    const SizedBox(height: 2),
                    Text(
                      hayAlertas ? '${badge.total} sin leer' : 'Comunicados del colegio',
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.55)),
                    ),
                  ],
                ),
              ),
              if (hayAlertas)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: theme.colorScheme.error, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    '${badge.total}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: theme.colorScheme.onError),
                  ),
                )
              else
                Icon(Icons.arrow_forward_rounded, size: 16, color: _color),
            ],
          ),
        ),
      ),
    );
  }
}