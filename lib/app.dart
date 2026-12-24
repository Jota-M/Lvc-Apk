import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/role_routes.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'screens/welcome_splash_screen.dart';

class LvcApp extends ConsumerStatefulWidget {
  const LvcApp({super.key});

  @override
  ConsumerState<LvcApp> createState() => _LvcAppState();
}

class _LvcAppState extends ConsumerState<LvcApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _splashCompletado = false;
  bool _vinoDeLogout = false;

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.autenticado != next.autenticado) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _navigatorKey.currentState?.popUntil((route) => route.isFirst);
        });

        if (prev?.autenticado == true && !next.autenticado) {
          setState(() {
            _vinoDeLogout = true;
            _splashCompletado = true;
          });
        }
      }
    });

    final mostrarDashboard =
        _splashCompletado && !authState.inicializando && authState.autenticado;

    final Widget activeHome = mostrarDashboard
        ? KeyedSubtree(
            key: const ValueKey('dashboard'),
            child: resolverPantallaPorRol(authState.usuario!.roles),
          )
        : KeyedSubtree(
            key: const ValueKey('welcome_splash'),
            child: WelcomeSplashScreen(
              isCheckingAuth: authState.inicializando,
              isAuthenticated: authState.autenticado,
              skipIntroDelay: _vinoDeLogout,
              onSplashFinished: () {
                if (mounted && !_splashCompletado) {
                  setState(() => _splashCompletado = true);
                }
              },
            ),
          );

    return MaterialApp(
      navigatorKey: _navigatorKey,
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
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: activeHome,
      ),
    );
  }
}
