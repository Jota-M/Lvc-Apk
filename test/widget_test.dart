// Tests de arranque y pantalla de presentación (Splash + Bienvenida + Login).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:lvc_platform/app.dart';
import 'package:lvc_platform/screens/welcome_splash_screen.dart';

void main() {
  testWidgets('LvcApp arranca sin errores', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: LvcApp()));

    await tester.pump();
    expect(find.byType(WelcomeSplashScreen), findsOneWidget);
  });

  testWidgets(
    'WelcomeSplashScreen muestra bienvenida, sube el login sobre el mismo fondo y permite volver',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var splashFinishedCalled = false;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: WelcomeSplashScreen(
              isCheckingAuth: false,
              isAuthenticated: false,
              onSplashFinished: () => splashFinishedCalled = true,
            ),
          ),
        ),
      );

      // Durante el intro muestra el loader de arranque
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Iniciando plataforma...'), findsOneWidget);
      expect(splashFinishedCalled, isFalse);

      // Al finalizar el intro (1400ms) + transición aparece la bienvenida
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pump(const Duration(milliseconds: 600));
      expect(splashFinishedCalled, isTrue);
      expect(find.text('LA VOZ DE CRISTO'), findsOneWidget);
      expect(find.text('INICIAR SESIÓN'), findsOneWidget);

      // Tocar INICIAR SESIÓN sube el formulario glassmorphism en la misma pantalla
      await tester.tap(find.text('INICIAR SESIÓN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(WelcomeSplashScreen), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(find.text('Usuario o Email'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('INGRESAR'), findsOneWidget);

      // Tocar el botón Volver regresa a la tarjeta de bienvenida
      await tester.tap(find.byTooltip('Volver'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('INICIAR SESIÓN'), findsOneWidget);
      expect(find.text('INGRESAR'), findsNothing);
    },
  );

  testWidgets(
    'WelcomeSplashScreen no muestra botón de login si ya está autenticado',
    (WidgetTester tester) async {
      var splashFinishedCalled = false;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: WelcomeSplashScreen(
              isCheckingAuth: false,
              isAuthenticated: true,
              onSplashFinished: () => splashFinishedCalled = true,
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(splashFinishedCalled, isTrue);
      expect(find.text('INICIAR SESIÓN'), findsNothing);
      expect(find.text('INGRESAR'), findsNothing);
    },
  );

  testWidgets(
    'WelcomeSplashScreen no desborda en pantalla compacta 360x640 (bienvenida y login)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: WelcomeSplashScreen(
              isCheckingAuth: false,
              isAuthenticated: false,
              skipIntroDelay: true,
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('INICIAR SESIÓN'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verificar también el formulario de login en viewport compacto
      await tester.ensureVisible(find.text('INICIAR SESIÓN'));
      await tester.pump();
      await tester.tap(find.text('INICIAR SESIÓN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('INGRESAR'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
