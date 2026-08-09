// Test básico de arranque de la app.
//
// Verifica que LvcApp se construye sin errores. Como la pantalla inicial
// depende de authProvider (login o dashboard según el rol), este test
// solo comprueba que el árbol de widgets se levanta sin excepciones.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:lvc_platform/app.dart';

void main() {
  testWidgets('LvcApp arranca sin errores', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: LvcApp(),
      ),
    );

    // Al no haber sesión iniciada, debería mostrar el loader o el login.
    // No afirmamos texto específico todavía — solo que no explota.
    await tester.pump();
  });
}