import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/role_routes.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/alertas_badge_provider.dart';
import 'providers/notificacion_provider.dart';
import 'screens/dashboard/padre/aviso_detalle_screen.dart';
import 'screens/welcome_splash_screen.dart';
import 'services/push_service.dart';

class LvcApp extends ConsumerStatefulWidget {
  const LvcApp({super.key});

  @override
  ConsumerState<LvcApp> createState() => _LvcAppState();
}

class _LvcAppState extends ConsumerState<LvcApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _splashCompletado = false;
  bool _vinoDeLogout = false;
  int? _notificacionPendienteId;

  @override
  void initState() {
    super.initState();
    PushService.configurarListeners(
      onMensajeEnPrimerPlano: () {
        if (!mounted || !ref.read(authProvider).autenticado) return;
        ref.read(alertasBadgeProvider.notifier).refrescar();
        ref.read(bandejaProvider.notifier).refrescar();
      },
      onAbrirNotificacion: _manejarAperturaNotificacion,
    );
    PushService.obtenerNotificacionInicial().then((id) {
      if (id != null && mounted) {
        _manejarAperturaNotificacion(id);
      }
    });
  }

  @override
  void dispose() {
    PushService.cancelarListeners();
    super.dispose();
  }

  void _manejarAperturaNotificacion(int id) {
    _notificacionPendienteId = id;
    _intentarAbrirNotificacionPendiente();
  }

  void _intentarAbrirNotificacionPendiente() {
    if (!mounted || _notificacionPendienteId == null) return;
    final authState = ref.read(authProvider);
    if (!_splashCompletado || authState.inicializando || !authState.autenticado) {
      return;
    }
    final id = _notificacionPendienteId!;
    _notificacionPendienteId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => AvisoDetalleScreen(notificacionId: id),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.autenticado != next.autenticado) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _navigatorKey.currentState?.popUntil((route) => route.isFirst);
          if (next.autenticado) {
            _intentarAbrirNotificacionPendiente();
          }
        });

        if (prev?.autenticado == true && !next.autenticado) {
          _notificacionPendienteId = null;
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
                  _intentarAbrirNotificacionPendiente();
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
