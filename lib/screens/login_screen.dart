import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../widgets/gradient_text.dart';

/// Tarjeta glassmorphism reutilizable con el formulario de inicio de sesión.
///
/// Está pensada para renderizarse sobre el fondo cinematográfico azul noche
/// tanto dentro de `WelcomeSplashScreen` (con animación deslizante hacia arriba)
/// como dentro de `LoginScreen` si se abre de forma independiente.
class LoginFormCard extends HookConsumerWidget {
  const LoginFormCard({super.key});

  static const _goldGradient = [
    Color(0xFFFFF3B0),
    Color(0xFFFACC15),
    Color(0xFFF59E0B),
  ];

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credentialCtrl = useTextEditingController();
    final passwordCtrl = useTextEditingController();
    final credentialFocus = useFocusNode();
    final passwordFocus = useFocusNode();
    final obscurePassword = useState(true);
    final credentialError = useState<String?>(null);
    final passwordError = useState<String?>(null);
    final validationBanner = useState<String?>(null);
    final authState = ref.watch(authProvider);

    void clearServerAndBannerError() {
      validationBanner.value = null;
      ref.read(authProvider.notifier).limpiarError();
    }

    Future<void> handleLogin() async {
      final credential = credentialCtrl.text.trim();
      final password = passwordCtrl.text;

      String? credErr;
      if (credential.isEmpty) {
        credErr = 'Ingresá tu usuario o correo electrónico';
      } else if (credential.contains(' ')) {
        credErr = 'El usuario o correo no puede tener espacios';
      } else if (credential.contains('@') &&
          !_emailRegex.hasMatch(credential)) {
        credErr = 'Ingresá un correo electrónico válido';
      }

      String? passErr;
      if (password.isEmpty) {
        passErr = 'Ingresá tu contraseña';
      }

      credentialError.value = credErr;
      passwordError.value = passErr;

      if (credErr != null || passErr != null) {
        ref.read(authProvider.notifier).limpiarError();
        validationBanner.value = (credErr != null && passErr != null)
            ? 'Completá tu usuario y contraseña para ingresar.'
            : null;
        if (credErr != null) {
          credentialFocus.requestFocus();
        } else {
          passwordFocus.requestFocus();
        }
        return;
      }

      validationBanner.value = null;
      FocusScope.of(context).unfocus();
      try {
        await ref.read(authProvider.notifier).login(credential, password);
      } catch (_) {
        // el error ya queda en authState.error, se muestra arriba
      }
    }

    InputDecoration darkGlassDecoration({
      required String label,
      required IconData prefixIcon,
      String? errorText,
      Widget? suffixIcon,
    }) {
      final hasError = errorText != null;
      final enabledBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
      );
      final focusedBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.darkPrimary, width: 1.6),
      );
      final disabledBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
      );
      final errorBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.2),
      );
      final focusedErrorBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.6),
      );

      return InputDecoration(
        labelText: label,
        errorText: errorText,
        errorMaxLines: 2,
        errorStyle: const TextStyle(
          color: Color(0xFFFFB4AB),
          fontSize: 12,
          height: 1.25,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08),
        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
        floatingLabelStyle: TextStyle(
          color: hasError ? const Color(0xFFFFB4AB) : const Color(0xFFFFF3B0),
          fontWeight: FontWeight.w600,
        ),
        prefixIcon: Icon(prefixIcon),
        prefixIconColor: hasError
            ? const Color(0xFFFFB4AB)
            : Colors.white.withValues(alpha: 0.72),
        suffixIcon: suffixIcon,
        suffixIconColor: Colors.white.withValues(alpha: 0.72),
        border: enabledBorder,
        enabledBorder: enabledBorder,
        focusedBorder: focusedBorder,
        disabledBorder: disabledBorder,
        errorBorder: errorBorder,
        focusedErrorBorder: focusedErrorBorder,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      );
    }

    final bannerMessage = authState.error ?? validationBanner.value;
    final isServerError = authState.error != null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          decoration: BoxDecoration(
            color: const Color(0xAD07162A),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.38),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Indicador superior estilo hoja deslizante
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),

              // Título de bienvenida
              const GradientText(
                'Bienvenido',
                colors: _goldGradient,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Ingresá tus credenciales para continuar',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Colors.white.withValues(alpha: 0.74),
                ),
              ),
              const SizedBox(height: 22),

              // Banner animado de error o aviso de validación
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: bannerMessage == null
                      ? const SizedBox.shrink(key: ValueKey('no_banner'))
                      : Padding(
                          key: ValueKey('${isServerError}_$bannerMessage'),
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: isServerError
                                  ? Colors.redAccent.withValues(alpha: 0.16)
                                  : AppColors.darkPrimary.withValues(
                                      alpha: 0.14,
                                    ),
                              border: Border.all(
                                color: isServerError
                                    ? Colors.redAccent.withValues(alpha: 0.45)
                                    : AppColors.darkPrimary.withValues(
                                        alpha: 0.42,
                                      ),
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isServerError
                                      ? Icons.error_outline_rounded
                                      : Icons.info_outline_rounded,
                                  color: isServerError
                                      ? const Color(0xFFFFB4AB)
                                      : const Color(0xFFFFF3B0),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    bannerMessage,
                                    style: TextStyle(
                                      color: isServerError
                                          ? const Color(0xFFFFB4AB)
                                          : const Color(0xFFFFF3B0),
                                      fontSize: 13,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
              ),

              // Campo usuario
              TextField(
                controller: credentialCtrl,
                focusNode: credentialFocus,
                enabled: !authState.cargando,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (credentialError.value != null) {
                    credentialError.value = null;
                  }
                  clearServerAndBannerError();
                },
                onSubmitted: (_) => passwordFocus.requestFocus(),
                style: const TextStyle(color: Colors.white, fontSize: 15),
                cursorColor: AppColors.darkPrimary,
                decoration: darkGlassDecoration(
                  label: 'Usuario o Email',
                  prefixIcon: Icons.person_outline_rounded,
                  errorText: credentialError.value,
                ),
              ),
              const SizedBox(height: 14),

              // Campo contraseña
              TextField(
                controller: passwordCtrl,
                focusNode: passwordFocus,
                enabled: !authState.cargando,
                obscureText: obscurePassword.value,
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  if (passwordError.value != null) {
                    passwordError.value = null;
                  }
                  clearServerAndBannerError();
                },
                onSubmitted: (_) => handleLogin(),
                style: const TextStyle(color: Colors.white, fontSize: 15),
                cursorColor: AppColors.darkPrimary,
                decoration: darkGlassDecoration(
                  label: 'Contraseña',
                  prefixIcon: Icons.lock_outline_rounded,
                  errorText: passwordError.value,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscurePassword.value
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        obscurePassword.value = !obscurePassword.value,
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Botón principal dorado
              SizedBox(
                width: double.infinity,
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.darkPrimary,
                        AppColors.darkPrimaryVariant,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.darkPrimary.withValues(alpha: 0.30),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: authState.cargando ? null : handleLogin,
                      child: Center(
                        child: authState.cargando
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Color(0xFF07162A),
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'INGRESAR',
                                    style: TextStyle(
                                      color: Color(0xFF07162A),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(
                                    Icons.login_rounded,
                                    color: Color(0xFF07162A),
                                    size: 20,
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: const Color(0xFF040B16),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/fondo.png',
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.34, 0.68, 1.0],
                    colors: [
                      Color(0xD9051224),
                      Color(0x78091E3A),
                      Color(0xCC07162B),
                      Color(0xFA040B16),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 16),
                                  Hero(
                                    tag: 'lvc-shield-logo',
                                    child: Image.asset(
                                      'assets/images/logo.png',
                                      width: 90,
                                      height: 90,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'UNIDAD EDUCATIVA PARTICULAR',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 2.0,
                                      color: Colors.white.withValues(
                                        alpha: 0.78,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: GradientText(
                                      'LA VOZ DE CRISTO',
                                      colors: LoginFormCard._goldGradient,
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const LoginFormCard(),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Padres  ·  Estudiantes  ·  Docentes',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.6,
                                      color: Colors.white.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (canPop)
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, left: 12),
                    child: ClipOval(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0x8007162A),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            tooltip: 'Volver',
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
