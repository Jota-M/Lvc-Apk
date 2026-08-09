// import 'package:flutter/material.dart';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import '../providers/hijos_provider.dart';
// import '../widgets/hijo_card.dart';
// import 'mensualidades_screen.dart';
//
// class HijosScreen extends ConsumerWidget {
//   const HijosScreen({super.key});
//
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final hijosAsync = ref.watch(hijosProvider);
//
//     return Scaffold(
//       appBar: AppBar(title: const Text('Mis hijos')),
//       body: RefreshIndicator(
//         onRefresh: () => ref.refresh(hijosProvider.future),
//         child: hijosAsync.when(
//           loading: () => const Center(child: CircularProgressIndicator()),
//           error: (error, _) => _ErrorState(
//             onRetry: () => ref.invalidate(hijosProvider),
//           ),
//           data: (hijos) {
//             if (hijos.isEmpty) {
//               return const _EmptyState();
//             }
//             return ListView.builder(
//               padding: const EdgeInsets.symmetric(vertical: 12),
//               itemCount: hijos.length,
//               itemBuilder: (context, index) {
//                 final hijo = hijos[index];
//                 return HijoCard(
//                   hijo: hijo,
//                   onTap: () {
//                     Navigator.of(context).push(
//                       MaterialPageRoute(
//                         builder: (_) => MensualidadesScreen(hijo: hijo),
//                       ),
//                     );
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
//               child: Text(
//                 'No encontramos hijos vinculados a tu cuenta todavía.',
//                 textAlign: TextAlign.center,
//               ),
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
//                   const Text(
//                     'No pudimos cargar tus hijos. Deslizá hacia abajo o tocá reintentar.',
//                     textAlign: TextAlign.center,
//                   ),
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