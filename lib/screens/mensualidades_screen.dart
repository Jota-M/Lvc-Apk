// import 'package:flutter/material.dart';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import '../models/hijo.dart';
// import '../providers/mensualidades_provider.dart';
// import '../widgets/mensualidad_card.dart';
// import 'qr_pago_screen.dart';
//
// class MensualidadesScreen extends ConsumerWidget {
//   const MensualidadesScreen({super.key, required this.hijo});
//
//   final Hijo hijo;
//
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final mensualidadesAsync = ref.watch(mensualidadesProvider(hijo.estudianteId));
//
//     return Scaffold(
//       appBar: AppBar(title: Text(hijo.nombreCompleto)),
//       body: RefreshIndicator(
//         onRefresh: () => ref.refresh(mensualidadesProvider(hijo.estudianteId).future),
//         child: mensualidadesAsync.when(
//           loading: () => const Center(child: CircularProgressIndicator()),
//           error: (error, _) => _ErrorState(
//             onRetry: () => ref.invalidate(mensualidadesProvider(hijo.estudianteId)),
//           ),
//           data: (mensualidades) {
//             if (mensualidades.isEmpty) {
//               return const _EmptyState();
//             }
//             return ListView.builder(
//               padding: const EdgeInsets.symmetric(vertical: 12),
//               itemCount: mensualidades.length,
//               itemBuilder: (context, index) {
//                 final m = mensualidades[index];
//                 return MensualidadCard(
//                   mensualidad: m,
//                   onPagar: () async {
//                     final pagado = await Navigator.of(context).push<bool>(
//                       MaterialPageRoute(
//                         builder: (_) => QrPagoScreen(mensualidadId: m.mensualidadId),
//                       ),
//                     );
//                     if (pagado == true) {
//                       ref.invalidate(mensualidadesProvider(hijo.estudianteId));
//                     }
//                   },
//                 );
//               },
//             );
//           },
//         ),
//       ),
//     );
//   }
// }
//
// class _EmptyState extends StatelessWidget {
//   const _EmptyState();
//
//   @override
//   Widget build(BuildContext context) {
//     return LayoutBuilder(
//       builder: (context, constraints) => SingleChildScrollView(
//         physics: const AlwaysScrollableScrollPhysics(),
//         child: ConstrainedBox(
//           constraints: BoxConstraints(minHeight: constraints.maxHeight),
//           child: const Center(
//             child: Padding(
//               padding: EdgeInsets.all(24),
//               child: Text('Este estudiante no tiene mensualidades registradas.', textAlign: TextAlign.center),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// class _ErrorState extends StatelessWidget {
//   const _ErrorState({required this.onRetry});
//
//   final VoidCallback onRetry;
//
//   @override
//   Widget build(BuildContext context) {
//     return LayoutBuilder(
//       builder: (context, constraints) => SingleChildScrollView(
//         physics: const AlwaysScrollableScrollPhysics(),
//         child: ConstrainedBox(
//           constraints: BoxConstraints(minHeight: constraints.maxHeight),
//           child: Center(
//             child: Padding(
//               padding: const EdgeInsets.all(24),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   const Icon(Icons.error_outline, size: 40, color: Colors.redAccent),
//                   const SizedBox(height: 12),
//                   const Text('No pudimos cargar las mensualidades.', textAlign: TextAlign.center),
//                   const SizedBox(height: 12),
//                   OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }