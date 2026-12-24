import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../providers/hijos_provider.dart';
import '../../../widgets/hijo_card.dart';

/// Paso intermedio genérico: "elegí para qué hijo" antes de entrar a un
/// módulo (Notas, Asistencia, Tareas...). Se reutiliza para todos los
/// módulos que muestran datos de un hijo a la vez, así no hay que
/// reescribir esta pantalla cada vez.
class SeleccionarHijoScreen extends ConsumerWidget {
  const SeleccionarHijoScreen({
    super.key,
    required this.titulo,
    required this.destino,
  });

  final String titulo;
  final Widget Function(Hijo hijo) destino;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hijosAsync = ref.watch(hijosProvider);

    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: hijosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('No pudimos cargar tus hijos.')),
        data: (hijos) {
          if (hijos.isEmpty) {
            return const Center(
              child: Text('No tenés hijos vinculados todavía.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: hijos.length,
            itemBuilder: (context, index) {
              final hijo = hijos[index];
              return HijoCard(
                hijo: hijo,
                mostrarBadgesPago: false,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => destino(hijo))),
              );
            },
          );
        },
      ),
    );
  }
}
