import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lvc_platform/providers/auth_provider.dart';
import 'package:lvc_platform/widgets/confirmar_logout_dialog.dart';

class _SpyAuthNotifier extends AuthNotifier {
  int logoutCalls = 0;

  @override
  AuthState build() => const AuthState();

  @override
  Future<void> logout() async {
    logoutCalls++;
  }
}

void main() {
  Widget buildTestApp(_SpyAuthNotifier notifier) {
    return ProviderScope(
      overrides: [authProvider.overrideWith(() => notifier)],
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => ElevatedButton(
              onPressed: () => confirmarYCerrarSesion(context, ref),
              child: const Text('Salir'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('muestra advertencia y no cierra sesión si se cancela', (
    tester,
  ) async {
    final notifier = _SpyAuthNotifier();
    await tester.pumpWidget(buildTestApp(notifier));

    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();

    expect(find.text('¿Cerrar sesión?'), findsOneWidget);
    expect(
      find.textContaining('dejarás de recibir notificaciones'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(notifier.logoutCalls, 0);
  });

  testWidgets('ejecuta logout solo cuando el usuario confirma', (tester) async {
    final notifier = _SpyAuthNotifier();
    await tester.pumpWidget(buildTestApp(notifier));

    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(notifier.logoutCalls, 1);
  });
}
