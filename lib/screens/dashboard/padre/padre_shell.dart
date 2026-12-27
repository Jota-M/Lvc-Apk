import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/hijos_provider.dart';
import '../../../providers/alertas_badge_provider.dart';
import '../../../providers/seguimiento_provider.dart';
import '../../../models/seguimiento.dart';
import '../../../models/hijo.dart';
import '../../../widgets/notificacion_campana.dart';
import '../../../widgets/confirmar_logout_dialog.dart';
import '../../../widgets/carrusel_colegio.dart';
import '../../../widgets/institucion_header.dart';
import '../../../widgets/modulo_card.dart';
import 'pagos_screen.dart';
import 'configuracion_screen.dart';
import 'seleccionar_hijo_screen.dart';
import 'notas_screen.dart';
import 'asistencia_screen.dart';
import 'tareas_screen.dart';
import 'alertas_screen.dart';
import 'seguimiento_screen.dart';

/// Hub del padre — header institucional, saludo, carrusel de fotos del
/// colegio y grid de módulos con acento de color por card.
class PadreShell extends ConsumerWidget {
  const PadreShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final hijosAsync = ref.watch(hijosProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hijosData = hijosAsync.valueOrNull;
    final cuotasPendientes = hijosData == null
        ? 0
        : hijosData.fold<int>(0, (sum, h) => sum + h.mensualidadesPendientes);
    final totalCuotas = hijosData == null
        ? 0
        : hijosData.fold<int>(0, (sum, h) => sum + h.totalMensualidades);
    final pagadasCuotas = hijosData == null
        ? 0
        : hijosData.fold<int>(0, (sum, h) => sum + h.mensualidadesPagadas);
    final pagosSubtitle = totalCuotas > 0
        ? '$pagadasCuotas/$totalCuotas cuotas pagadas'
        : 'Cuotas y QR';
    final String? pagosBadgeText;
    final Color? pagosBadgeColor;
    if (hijosData != null && cuotasPendientes > 0) {
      pagosBadgeText =
          '$cuotasPendientes ${cuotasPendientes == 1 ? 'pendiente' : 'pendientes'}';
      pagosBadgeColor = const Color(0xFFDC2626);
    } else if (hijosData != null && hijosData.isNotEmpty) {
      pagosBadgeText = 'Al día';
      pagosBadgeColor = const Color(0xFF16A34A);
    } else {
      pagosBadgeText = null;
      pagosBadgeColor = null;
    }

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
          hijosAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => const _HijosNoDisponible(),
            data: (hijos) => _SaludoHeader(hijos: hijos),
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
                child: Text(
                  'Tus módulos',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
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
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.45,
            children: [
              ModuloCard(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Pagos',
                subtitle: pagosSubtitle,
                color: isDark
                    ? const Color(0xFFFACC15)
                    : const Color(0xFFF4B400),
                badgeText: pagosBadgeText,
                badgeColor: pagosBadgeColor,
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PagosScreen()),
                ),
              ),
              ModuloCard(
                icon: Icons.workspace_premium_rounded,
                label: 'Notas',
                subtitle: 'Calificaciones y boletín',
                color: const Color(0xFF22C55E),
                badgeText: 'Boletín',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SeleccionarHijoScreen(
                      titulo: 'Notas',
                      destino: (hijo) => NotasScreen(hijo: hijo),
                    ),
                  ),
                ),
              ),
              ModuloCard(
                icon: Icons.event_available_rounded,
                label: 'Asistencia',
                subtitle: 'Registro y permisos',
                color: const Color(0xFF3B9CFF),
                badgeText: 'Diario',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SeleccionarHijoScreen(
                      titulo: 'Asistencia',
                      destino: (hijo) => AsistenciaScreen(hijo: hijo),
                    ),
                  ),
                ),
              ),
              ModuloCard(
                icon: Icons.task_alt_rounded,
                label: 'Tareas',
                subtitle: 'Actividades y entregas',
                color: const Color(0xFFB25CE5),
                badgeText: 'Entregas',
                style: ModuloCardStyle.obsidian,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SeleccionarHijoScreen(
                      titulo: 'Tareas',
                      destino: (hijo) => TareasScreen(hijo: hijo),
                    ),
                  ),
                ),
              ),
              const _AvisosModuloCard(),
              const _SeguimientoModuloCard(),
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

/// Saludo dinámico por hora del día + "¡Bienvenido a tu espacio familiar!" +
/// fila horizontal compacta con el primer nombre y primer apellido de cada hijo.
class _SaludoHeader extends StatelessWidget {
  const _SaludoHeader({required this.hijos});

  final List<Hijo> hijos;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final hour = DateTime.now().hour;
    final saludoHora = hour < 12
        ? 'Buenos días 👋'
        : (hour < 19 ? 'Buenas tardes 👋' : 'Buenas noches 👋');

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
                  const Text(
                    '¡Bienvenido a tu espacio familiar!',
                    style: TextStyle(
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
            InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ConfiguracionScreen()),
              ),
              child: CircleAvatar(
                radius: 22,
                backgroundColor: primary.withValues(alpha: 0.15),
                child: Icon(Icons.person_rounded, color: primary, size: 22),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (hijos.isEmpty)
          Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 15,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
              const SizedBox(width: 6),
              Text(
                'Sin hijos vinculados',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < hijos.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Container(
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
                        Icon(
                          Icons.person_outline_rounded,
                          size: 14,
                          color: primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          hijos[i].nombreCorto,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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

/// Card de "Avisos" en el grid de módulos — mismo estilo que Pagos/Notas/
/// Asistencia/Tareas. El contador viene de alertasBadgeProvider.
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

/// Card de "Seguimiento" en el grid de módulos — observaciones de
/// comportamiento/conducta que los docentes registran en clase. Se pone
/// roja en vez de violeta si algún hijo tiene una observación urgente.
class _SeguimientoModuloCard extends ConsumerWidget {
  const _SeguimientoModuloCard();

  static const _color = Color(0xFF8B5CF6);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(seguimientoBadgeHomeProvider);
    final noLeidas = dataAsync.valueOrNull?.noLeidas ?? 0;
    final hayUrgentes = dataAsync.valueOrNull?.observaciones
            .any((o) => o.nivelRelevancia == NivelRelevancia.urgente) ??
        false;
    final color = hayUrgentes ? const Color(0xFFDC2626) : _color;

    final String? badgeText;
    final Color? badgeColor;
    if (hayUrgentes) {
      badgeText = noLeidas > 1 ? '$noLeidas urgentes' : 'Urgente';
      badgeColor = const Color(0xFFDC2626);
    } else if (noLeidas > 0) {
      badgeText = '$noLeidas sin leer';
      badgeColor = _color;
    } else if (dataAsync.hasValue) {
      badgeText = 'Al día';
      badgeColor = const Color(0xFF16A34A);
    } else {
      badgeText = null;
      badgeColor = null;
    }

    return ModuloCard(
      icon: hayUrgentes ? Icons.error_rounded : Icons.insights_rounded,
      label: 'Seguimiento',
      subtitle: 'Conducta y reportes',
      color: color,
      badgeText: badgeText,
      badgeColor: badgeColor,
      style: ModuloCardStyle.obsidian,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SeleccionarHijoScreen(
            titulo: 'Seguimiento',
            destino: (hijo) => SeguimientoScreen(hijoInicial: hijo),
          ),
        ),
      ),
    );
  }
}
