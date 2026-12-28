import 'package:flutter/material.dart';
export '../../../../widgets/selector_hijos_layout.dart';
import '../../../../widgets/selector_hijos_layout.dart';

/// Parsea un color hexadecimal (`#RRGGBB`, `#RGB` o `#AARRGGBB`) de forma segura.
/// Si llega `null`, vacío (`""`, `"#"`), o inválido, devuelve [fallback].
Color parseHexColor(String? hex, Color fallback) {
  if (hex == null) return fallback;
  final clean = hex
      .trim()
      .replaceFirst('#', '')
      .replaceFirst('0x', '')
      .replaceFirst('0X', '');
  if (clean.length == 3) {
    final expanded = clean.split('').map((c) => '$c$c').join();
    final val = int.tryParse('FF$expanded', radix: 16);
    return val != null ? Color(val) : fallback;
  }
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    return val != null ? Color(val) : fallback;
  }
  if (clean.length == 8) {
    final val = int.tryParse(clean, radix: 16);
    if (val == null) return fallback;
    final parsed = Color(val);
    return parsed.a == 0 ? fallback : parsed;
  }
  return fallback;
}

/// Tarjeta limpia reutilizable alineada con el estilo Obsidian/Light de
/// Padre (`AlertasScreen` / `HijoSelectorItemCard`) y Docente
/// (`DocenteSurfaceCard`).
class EstudianteSurfaceCard extends StatelessWidget {
  const EstudianteSurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(15),
    this.margin = const EdgeInsets.only(bottom: 12),
    this.highlighted = false,
    this.accentOverride,
    this.borderRadius = 18,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final bool highlighted;
  final Color? accentOverride;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accent = accentOverride ?? p.accent;
    final bgColor = highlighted
        ? Color.alphaBlend(
            accent.withValues(alpha: p.isDark ? 0.10 : 0.045),
            p.cardBg,
          )
        : p.cardBg;
    final borderColor = highlighted
        ? accent.withValues(alpha: p.isDark ? 0.38 : 0.30)
        : (p.isDark
            ? Colors.white.withValues(alpha: 0.12)
            : accent.withValues(alpha: 0.12));

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: p.isDark
                  ? Colors.black.withValues(alpha: 0.32)
                  : const Color(0xFF0288D1).withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
            side: BorderSide(color: borderColor, width: highlighted ? 1.3 : 1.0),
          ),
          child: onTap != null
              ? InkWell(
                  borderRadius: BorderRadius.circular(borderRadius),
                  onTap: onTap,
                  child: Padding(padding: padding, child: child),
                )
              : Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Caja de ícono redondeada con fondo tintado sutil y contraste automático.
class EstudianteIconBox extends StatelessWidget {
  const EstudianteIconBox({
    super.key,
    required this.icon,
    this.color,
    this.size = 42,
    this.iconSize = 21,
    this.borderRadius = 12,
  });

  final IconData icon;
  final Color? color;
  final double size;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final effectiveColor = (color ?? p.accent).withValues(alpha: 1.0);
    final iconColor = color == null
        ? (p.isDark ? p.accent : p.accentDark)
        : (p.isDark
            ? Color.lerp(effectiveColor, Colors.white, 0.2)!
            : (effectiveColor.computeLuminance() > 0.72
                ? Color.lerp(effectiveColor, Colors.black, 0.35)!
                : effectiveColor));

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: p.isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

/// Pequeño círculo tintado con chevron derecho para tarjetas navegables.
class EstudianteChevronCircle extends StatelessWidget {
  const EstudianteChevronCircle({
    super.key,
    this.color,
    this.size = 32,
    this.iconSize = 19,
  });

  final Color? color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final effective = (color ?? p.accent).withValues(alpha: 1.0);
    final iconColor = color == null
        ? (p.isDark ? p.accent : p.accentDark)
        : (p.isDark
            ? Color.lerp(effective, Colors.white, 0.24)!
            : (effective.computeLuminance() > 0.72
                ? Color.lerp(effective, Colors.black, 0.35)!
                : effective));

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: effective.withValues(alpha: p.isDark ? 0.16 : 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.chevron_right_rounded,
        color: iconColor,
        size: iconSize,
      ),
    );
  }
}

/// Encabezado de sección estándar con ícono, título, pill contador y trailing opcional.
class EstudianteSectionHeader extends StatelessWidget {
  const EstudianteSectionHeader({
    super.key,
    required this.icon,
    required this.titulo,
    this.countLabel,
    this.trailing,
  });

  final IconData icon;
  final String titulo;
  final String? countLabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          Icon(icon, size: 19, color: p.titleColor),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: p.titleColor,
                    ),
                  ),
                ),
                if (countLabel != null && countLabel!.trim().isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: p.accent.withValues(alpha: p.isDark ? 0.30 : 0.20),
                      ),
                    ),
                    child: Text(
                      countLabel!,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: accentText,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Pill compacta de estado/etiqueta con contraste automático claro/oscuro.
class EstudianteBadgePill extends StatelessWidget {
  const EstudianteBadgePill({
    super.key,
    required this.label,
    this.color,
    this.icon,
    this.emoji,
    this.monospace = false,
  });

  final String label;
  final Color? color;
  final IconData? icon;
  final String? emoji;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final c = color ?? p.accent;
    final textColor = color == null
        ? (p.isDark ? p.accent : p.accentDark)
        : (p.isDark
            ? Color.lerp(c, Colors.white, 0.28)!
            : Color.lerp(c, Colors.black, 0.18)!);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: p.isDark ? 0.16 : 0.11),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: c.withValues(alpha: p.isDark ? 0.30 : 0.20),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textWidget = Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFamily: monospace ? 'monospace' : null,
              color: textColor,
            ),
          );
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (emoji != null) ...[
                Text(emoji!, style: const TextStyle(fontSize: 10.5)),
                const SizedBox(width: 4),
              ] else if (icon != null) ...[
                Icon(icon, size: 12, color: textColor),
                const SizedBox(width: 4),
              ],
              if (constraints.hasBoundedWidth)
                Flexible(child: textWidget)
              else
                textWidget,
            ],
          );
        },
      ),
    );
  }
}

/// Envuelve `SelectorHijosStateCard` dentro de un scroll con
/// `AlwaysScrollableScrollPhysics` para que `RefreshIndicator` funcione en
/// estados vacíos o de error.
class EstudiantePullToRefreshState extends StatelessWidget {
  const EstudiantePullToRefreshState({
    super.key,
    required this.icon,
    required this.mensaje,
    this.onRetry,
  });

  final IconData icon;
  final String mensaje;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: SelectorHijosStateCard(
            icon: icon,
            mensaje: mensaje,
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}

/// Barra de pestañas segmentada estilo pill reutilizable, alineada con
/// `DocenteSegmentedTabBar` y `_SegmentedTabs` del módulo de Padres.
class EstudianteSegmentedTabBar extends StatelessWidget {
  const EstudianteSegmentedTabBar({
    super.key,
    this.controller,
    required this.tabs,
    this.isScrollable = false,
    this.margin = const EdgeInsets.fromLTRB(16, 4, 16, 8),
  });

  final TabController? controller;
  final List<Widget> tabs;
  final bool isScrollable;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return Container(
      margin: margin,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: p.accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : p.accent.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TabBar(
        controller: controller,
        isScrollable: isScrollable,
        tabAlignment: isScrollable ? TabAlignment.start : null,
        labelPadding: isScrollable
            ? const EdgeInsets.symmetric(horizontal: 14)
            : const EdgeInsets.symmetric(horizontal: 6),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        splashBorderRadius: BorderRadius.circular(12),
        indicator: BoxDecoration(
          color: p.accent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: p.accent.withValues(alpha: p.isDark ? 0.25 : 0.28),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        labelColor: p.isDark ? Colors.black : Colors.white,
        unselectedLabelColor: p.subtitleColor,
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.1,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        tabs: tabs,
      ),
    );
  }
}

/// Pestaña compacta para `EstudianteSegmentedTabBar` con ícono opcional.
Widget estudianteSegmentedTab({IconData? icon, required String label}) {
  return Tab(
    height: 38,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final textWidget = Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16),
              const SizedBox(width: 5),
            ],
            if (constraints.hasBoundedWidth)
              Flexible(child: textWidget)
            else
              textWidget,
          ],
        );
      },
    ),
  );
}
