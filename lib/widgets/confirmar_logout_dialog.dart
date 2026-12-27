import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../providers/auth_provider.dart';

/// Muestra un diálogo de confirmación advirtiendo que al cerrar sesión se
/// dejarán de recibir notificaciones en el celular, y solo ejecuta `logout()`
/// si el usuario confirma explícitamente.
Future<void> confirmarYCerrarSesion(BuildContext context, WidgetRef ref) async {
  final confirmar = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      return AlertDialog(
        icon: Icon(
          Icons.notifications_off_outlined,
          color: theme.colorScheme.error,
          size: 32,
        ),
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Si cerrás sesión, dejarás de recibir notificaciones de comunicados y avisos del colegio en este celular hasta que vuelvas a iniciar sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      );
    },
  );

  if (confirmar == true) {
    await ref.read(authProvider.notifier).logout();
  }
}
