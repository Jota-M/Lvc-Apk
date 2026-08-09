import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/app_bottom_nav.dart';
import 'hijos_screen.dart';

class PadreShell extends HookConsumerWidget {
  const PadreShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = useState(0);
    final themeMode = ref.watch(themeModeProvider);

    final screens = [
      const _InicioPlaceholder(),
      const HijosScreen(),
      const _PlaceholderScreen(label: 'Avisos'),
      const _PlaceholderScreen(label: 'Perfil'),
    ];

    return Scaffold(
      appBar: currentIndex.value == 1
          ? null // HijosScreen trae su propio AppBar
          : AppBar(
        title: const Text('LVC-Proyect'),
        actions: [
          IconButton(
            icon: Icon(themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: screens[currentIndex.value],
      bottomNavigationBar: AppBottomNav(
        currentIndex: currentIndex.value,
        onTap: (i) => currentIndex.value = i,
      ),
    );
  }
}

class _InicioPlaceholder extends StatelessWidget {
  const _InicioPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Inicio — próximamente'));
  }
}

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(child: Text('$label — próximamente'));
  }
}