import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../widgets/gradient_text.dart';

class LoginScreen extends HookConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credentialCtrl = useTextEditingController();
    final passwordCtrl = useTextEditingController();
    final obscurePassword = useState(true);
    final authState = ref.watch(authProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final gradient = isDark ? AppColors.darkGradient : AppColors.lightGradient;

    Future<void> handleLogin() async {
      if (credentialCtrl.text.isEmpty || passwordCtrl.text.isEmpty) return;
      FocusScope.of(context).unfocus();
      try {
        await ref
            .read(authProvider.notifier)
            .login(credentialCtrl.text.trim(), passwordCtrl.text);
      } catch (_) {
        // el error ya queda en authState.error, se muestra abajo
      }
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Logo + nombre institución ──
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: gradient.first.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: gradient.first.withValues(alpha: 0.4)),
                  ),
                  child: Icon(Icons.school, size: 48, color: gradient.first),
                ),
                const SizedBox(height: 16),
                Text(
                  'UNIDAD EDUCATIVA PARTICULAR',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                GradientText(
                  'LA VOZ DE CRISTO',
                  colors: gradient,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 1),
                ),
                const SizedBox(height: 32),

                // ── Título de bienvenida ──
                GradientText(
                  'Bienvenido',
                  colors: gradient,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ingresá tus credenciales para continuar',
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 28),

                // ── Error ──
                if (authState.error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.08),
                      border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      authState.error!,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Campo usuario ──
                TextField(
                  controller: credentialCtrl,
                  enabled: !authState.cargando,
                  decoration: const InputDecoration(
                    labelText: 'Usuario o Email',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Campo contraseña ──
                TextField(
                  controller: passwordCtrl,
                  enabled: !authState.cargando,
                  obscureText: obscurePassword.value,
                  onSubmitted: (_) => handleLogin(),
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(obscurePassword.value
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => obscurePassword.value = !obscurePassword.value,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Botón ──
                SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: gradient),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ElevatedButton(
                      onPressed: authState.cargando ? null : handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: authState.cargando
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                          : const Text('INICIAR SESIÓN',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          )),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}