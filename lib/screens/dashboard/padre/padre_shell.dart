// import 'package:flutter/material.dart';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import '../../../providers/theme_provider.dart';
// import '../../../providers/auth_provider.dart';
// import '../../../providers/hijos_provider.dart';
// import 'hijos_screen.dart';
// import 'seleccionar_hijo_screen.dart';
// import 'notas_screen.dart';
// import 'asistencia_screen.dart';
//
// /// Hub del padre — mismo patrón que EstudianteShell y DocenteShell:
// /// header + lista de tiles de módulos. Sin bottom nav.
// class PadreShell extends ConsumerWidget {
//   const PadreShell({super.key});
//
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final themeMode = ref.watch(themeModeProvider);
//     final hijosAsync = ref.watch(hijosProvider);
//     final theme = Theme.of(context);
//
//     return Scaffold(
//       appBar: AppBar(
//         titleSpacing: 16,
//         title: const _InstitucionHeader(),
//         actions: [
//           _CircleIconButton(
//             icon: themeMode == ThemeMode.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
//             onTap: () => ref.read(themeModeProvider.notifier).toggle(),
//           ),
//           const SizedBox(width: 8),
//           _CircleIconButton(
//             icon: Icons.logout_rounded,
//             onTap: () => ref.read(authProvider.notifier).logout(),
//           ),
//           const SizedBox(width: 16),
//         ],
//       ),
//       body: ListView(
//         padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
//         children: [
//           hijosAsync.when(
//             loading: () => const Padding(
//               padding: EdgeInsets.all(24),
//               child: Center(child: CircularProgressIndicator()),
//             ),
//             error: (_, __) => const _HijosNoDisponible(),
//             data: (hijos) => _HijosSummaryHeader(hijos: hijos),
//           ),
//           const SizedBox(height: 28),
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Container(
//                 width: 4,
//                 height: 20,
//                 margin: const EdgeInsets.only(top: 3, right: 10),
//                 decoration: BoxDecoration(
//                   color: theme.colorScheme.primary,
//                   borderRadius: BorderRadius.circular(4),
//                 ),
//               ),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Tus módulos',
//                       style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       'Seguí el pago y el progreso de tus hijos desde acá.',
//                       style: TextStyle(
//                         fontSize: 12.5,
//                         color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 16),
//           _ModuloTile(
//             icon: Icons.payments_outlined,
//             label: 'Pagos',
//             subtitle: 'Revisa cuotas y realiza pagos QR',
//             color: theme.colorScheme.primary,
//             onTap: () => Navigator.of(context).push(
//               MaterialPageRoute(builder: (_) => const HijosScreen()),
//             ),
//           ),
//           _ModuloTile(
//             icon: Icons.grade_outlined,
//             label: 'Notas',
//             subtitle: 'Consulta las calificaciones de tus hijos',
//             color: theme.colorScheme.primary,
//             onTap: () => Navigator.of(context).push(
//               MaterialPageRoute(
//                 builder: (_) => SeleccionarHijoScreen(
//                   titulo: 'Notas',
//                   destino: (hijo) => NotasScreen(hijo: hijo),
//                 ),
//               ),
//             ),
//           ),
//           _ModuloTile(
//             icon: Icons.fact_check_outlined,
//             label: 'Asistencia',
//             subtitle: 'Controla la asistencia de tus hijos',
//             color: theme.colorScheme.primary,
//             onTap: () => Navigator.of(context).push(
//               MaterialPageRoute(
//                 builder: (_) => SeleccionarHijoScreen(
//                   titulo: 'Asistencia',
//                   destino: (hijo) => AsistenciaScreen(hijo: hijo),
//                 ),
//               ),
//             ),
//           ),
//           _ModuloTile(
//             icon: Icons.assignment_outlined,
//             label: 'Tareas',
//             subtitle: 'Revisa las tareas pendientes',
//             color: theme.colorScheme.primary,
//           ),
//           _ModuloTile(
//             icon: Icons.notifications_outlined,
//             label: 'Avisos',
//             subtitle: 'Comunicados del colegio',
//             color: theme.colorScheme.primary,
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// /// Header del AppBar: escudo + "UNIDAD EDUCATIVA PARTICULAR · LA VOZ DE CRISTO".
// class _InstitucionHeader extends StatelessWidget {
//   const _InstitucionHeader();
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final primary = theme.colorScheme.primary;
//
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         // TODO: confirma la ruta del escudo en tu pubspec.yaml (assets/images/).
//         ClipRRect(
//           borderRadius: BorderRadius.circular(6),
//           child: Image.asset(
//             'assets/images/logo_uc.png',
//             width: 34,
//             height: 34,
//             fit: BoxFit.contain,
//             errorBuilder: (_, __, ___) => Container(
//               width: 34,
//               height: 34,
//               decoration: BoxDecoration(
//                 color: primary.withValues(alpha: 0.15),
//                 borderRadius: BorderRadius.circular(6),
//               ),
//               child: Icon(Icons.shield_outlined, color: primary, size: 20),
//             ),
//           ),
//         ),
//         const SizedBox(width: 10),
//         Flexible(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               RichText(
//                 overflow: TextOverflow.ellipsis,
//                 text: TextSpan(
//                   style: TextStyle(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w800,
//                     height: 1.1,
//                     color: theme.colorScheme.onSurface,
//                   ),
//                   children: [
//                     const TextSpan(text: 'UNIDAD EDUCATIVA '),
//                     TextSpan(text: 'PARTICULAR', style: TextStyle(color: primary)),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 2),
//               Text(
//                 'LA VOZ DE CRISTO',
//                 overflow: TextOverflow.ellipsis,
//                 style: TextStyle(
//                   fontSize: 10.5,
//                   fontWeight: FontWeight.w600,
//                   letterSpacing: 0.4,
//                   color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// /// Botón redondo para acciones del AppBar (tema / logout).
// class _CircleIconButton extends StatelessWidget {
//   const _CircleIconButton({required this.icon, required this.onTap});
//
//   final IconData icon;
//   final VoidCallback onTap;
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     return Material(
//       color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
//       shape: const CircleBorder(),
//       child: InkWell(
//         onTap: onTap,
//         customBorder: const CircleBorder(),
//         child: Padding(
//           padding: const EdgeInsets.all(9),
//           child: Icon(icon, size: 19, color: theme.colorScheme.onSurface.withValues(alpha: 0.85)),
//         ),
//       ),
//     );
//   }
// }
//
// /// Tarjeta resumen: cuántos hijos tiene vinculados y sus nombres.
// class _HijosSummaryHeader extends StatelessWidget {
//   const _HijosSummaryHeader({required this.hijos});
//
//   final List<dynamic> hijos; // List<Hijo>
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final primary = theme.colorScheme.primary;
//     final nombres = hijos.map((h) => h.nombreCompleto as String).join(', ');
//
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
//       decoration: BoxDecoration(
//         color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: theme.dividerColor.withValues(alpha: 0.25)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               CircleAvatar(
//                 radius: 30,
//                 backgroundColor: primary.withValues(alpha: 0.15),
//                 child: Icon(Icons.family_restroom, color: primary, size: 26),
//               ),
//               const SizedBox(width: 16),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Hola 👋',
//                       style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       hijos.isEmpty
//                           ? 'Sin hijos vinculados'
//                           : hijos.length == 1
//                           ? '1 hijo/a inscrito/a'
//                           : '${hijos.length} hijos/as inscritos/as',
//                       style: TextStyle(
//                         fontWeight: FontWeight.w600,
//                         fontSize: 14,
//                         color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
//                       ),
//                     ),
//                     if (nombres.isNotEmpty) ...[
//                       const SizedBox(height: 8),
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                         decoration: BoxDecoration(
//                           color: primary.withValues(alpha: 0.14),
//                           borderRadius: BorderRadius.circular(20),
//                         ),
//                         child: Text(
//                           nombres,
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                           style: TextStyle(
//                             fontSize: 12,
//                             fontWeight: FontWeight.w700,
//                             color: primary,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 18),
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Icon(Icons.auto_awesome, size: 15, color: primary),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   'Acompañar de cerca es la mejor forma de ayudarlos a crecer.',
//                   style: TextStyle(
//                     fontSize: 13,
//                     fontStyle: FontStyle.italic,
//                     color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _HijosNoDisponible extends StatelessWidget {
//   const _HijosNoDisponible();
//
//   @override
//   Widget build(BuildContext context) {
//     return const Text('No se pudo cargar la lista de tus hijos.');
//   }
// }
//
// /// Tile de módulo: icono en circulito de color, título, subtítulo,
// /// chevron dentro de su propio botón circular.
// class _ModuloTile extends StatelessWidget {
//   const _ModuloTile({
//     required this.icon,
//     required this.label,
//     required this.subtitle,
//     required this.color,
//     this.onTap,
//   });
//
//   final IconData icon;
//   final String label;
//   final String subtitle;
//   final Color color;
//   final VoidCallback? onTap;
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final activo = onTap != null;
//     final tileColor = activo ? color : theme.colorScheme.onSurface.withValues(alpha: 0.4);
//
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       decoration: BoxDecoration(
//         color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: theme.dividerColor.withValues(alpha: 0.22)),
//       ),
//       child: Material(
//         color: Colors.transparent,
//         borderRadius: BorderRadius.circular(16),
//         child: InkWell(
//           borderRadius: BorderRadius.circular(16),
//           onTap: onTap,
//           child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
//             child: Row(
//               children: [
//                 Container(
//                   width: 44,
//                   height: 44,
//                   decoration: BoxDecoration(
//                     color: tileColor.withValues(alpha: 0.14),
//                     borderRadius: BorderRadius.circular(13),
//                   ),
//                   child: Icon(icon, color: tileColor, size: 22),
//                 ),
//                 const SizedBox(width: 14),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         label,
//                         style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
//                       ),
//                       const SizedBox(height: 2),
//                       Text(
//                         subtitle,
//                         style: TextStyle(
//                           fontSize: 12.5,
//                           color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 if (activo)
//                   Container(
//                     width: 32,
//                     height: 32,
//                     decoration: BoxDecoration(
//                       color: color.withValues(alpha: 0.12),
//                       shape: BoxShape.circle,
//                     ),
//                     child: Icon(Icons.chevron_right_rounded, color: color, size: 20),
//                   )
//                 else
//                   const Chip(
//                     label: Text('Próximamente', style: TextStyle(fontSize: 11)),
//                     visualDensity: VisualDensity.compact,
//                   ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/hijos_provider.dart';
import 'hijos_screen.dart';
import 'seleccionar_hijo_screen.dart';
import 'notas_screen.dart';
import 'asistencia_screen.dart';
import 'tareas_screen.dart';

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
          _ModuloTile(
            icon: Icons.fact_check_outlined,
            label: 'Asistencia',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SeleccionarHijoScreen(
                  titulo: 'Asistencia',
                  destino: (hijo) => AsistenciaScreen(hijo: hijo),
                ),
              ),
            ),
          ),
          _ModuloTile(
            icon: Icons.assignment_outlined,
            label: 'Tareas',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SeleccionarHijoScreen(
                  titulo: 'Tareas',
                  destino: (hijo) => TareasScreen(hijo: hijo),
                ),
              ),
            ),
          ),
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