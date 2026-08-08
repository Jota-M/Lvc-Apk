import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({super.key});

  // Fondo fijo (igual que el bottom nav y el drawer)
  static const _navyBg = Color(0xFF0B1220);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    final bgColor = isDark ? _navyBg : Colors.white;
    final subtitleColor = isDark ? Colors.white70 : Colors.black54;
    final iconColor = isDark ? Colors.white : Colors.black87;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: kToolbarHeight,
          child: Row(
            children: [
              const SizedBox(width: 12),
              // Logo
              Image.asset(
                'assets/images/logo.png',
                width: 42,
                height: 42,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 12),
              // Título
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                        children: [
                          TextSpan(
                            text: 'UNIDAD EDUCATIVA ',
                            style: TextStyle(color: subtitleColor),
                          ),
                          TextSpan(
                            text: 'PARTICULAR',
                            style: TextStyle(color: colorScheme.secondary),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'LA VOZ DE CRISTO',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              // Un solo botón: abre el Drawer (Scaffold.of busca el Scaffold padre)
              Builder(
                builder: (context) => IconButton(
                  icon: Icon(Icons.menu, color: iconColor),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}