import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/role_routes.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';

class LvcApp extends ConsumerWidget {
  const LvcApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final authState = ref.watch(authProvider);

    Widget home;
    if (authState.cargando) {
      home = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (authState.autenticado) {
      home = resolverPantallaPorRol(authState.usuario!.roles);
    } else {
      home = const LoginScreen();
    }

    return MaterialApp(
      title: 'LVC-Proyect',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // Requerido por cualquier widget que use MaterialLocalizations
      // (showDatePicker, showTimePicker, etc.) — sin esto explota con
      // "No MaterialLocalizations found" apenas se abre un date picker.
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'BO'),
        Locale('es'),
        Locale('en'),
      ],
      locale: const Locale('es', 'BO'),
      home: home,
    );
  }
}