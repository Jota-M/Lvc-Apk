import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Paleta compartida para las pantallas de selección de hijos / servicios del
/// módulo de padres (celeste en modo claro, ámbar sobre obsidiana en oscuro).
class SelectorHijosPalette {
  SelectorHijosPalette._({
    required this.isDark,
    required this.bgColor,
    required this.accent,
    required this.accentDark,
    required this.cardBg,
    required this.titleColor,
    required this.subtitleColor,
  });

  final bool isDark;
  final Color bgColor;
  final Color accent;
  final Color accentDark;
  final Color cardBg;
  final Color titleColor;
  final Color subtitleColor;

  factory SelectorHijosPalette.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SelectorHijosPalette._(
      isDark: isDark,
      bgColor: isDark ? AppColors.darkBackground : const Color(0xFFF7FAFD),
      accent: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
      accentDark:
          isDark ? AppColors.darkPrimaryVariant : AppColors.lightPrimaryVariant,
      cardBg: isDark ? const Color(0xFF15181F) : Colors.white,
      titleColor: isDark ? Colors.white : const Color(0xFF0F2942),
      subtitleColor: isDark
          ? Colors.white.withValues(alpha: 0.72)
          : const Color(0xFF3E566E),
    );
  }
}

/// Fondo reutilizable con el lavado superior izquierdo y las olas sutiles
/// inferiores en la paleta de `SelectorHijosPalette`.
class SubtleWavesBackdrop extends StatelessWidget {
  const SubtleWavesBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 175,
          child: IgnorePointer(
            child: CustomPaint(
              painter: _BottomWavePainter(accent: p.accent, isDark: p.isDark),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 165,
          child: IgnorePointer(
            child: CustomPaint(
              painter: _TopWavePainter(accent: p.accent, isDark: p.isDark),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Barra superior minimalista reutilizable para las pantallas de detalle del
/// módulo de padres (misma línea visual que `SelectorHijosLayout` y
/// `AsistenciaScreen`).
class PadreModuleTopBar extends StatelessWidget {
  const PadreModuleTopBar({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.trailingIcon,
    this.actions,
    this.onBack,
  });

  final String titulo;
  final String? subtitulo;
  final IconData? trailingIcon;
  final List<Widget>? actions;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final dividerColor = p.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : const Color(0xFFD5E3F0);
    final iconColor = p.isDark ? p.accent : p.accentDark;
    final hasActions = actions != null && actions!.isNotEmpty;

    return Padding(
      padding: EdgeInsets.fromLTRB(6, 6, hasActions ? 8 : 16, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_rounded, color: iconColor),
            tooltip: 'Volver',
          ),
          Container(width: 1, height: 24, color: dividerColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: p.titleColor,
                    letterSpacing: -0.3,
                    height: 1.1,
                  ),
                ),
                if (subtitulo != null && subtitulo!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      subtitulo!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.subtitleColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (hasActions) ...[
            const SizedBox(width: 6),
            Container(width: 1, height: 24, color: dividerColor),
            const SizedBox(width: 4),
            ...actions!,
          ] else if (trailingIcon != null) ...[
            const SizedBox(width: 12),
            Container(width: 1, height: 24, color: dividerColor),
            const SizedBox(width: 14),
            Icon(trailingIcon, color: iconColor, size: 24),
          ],
        ],
      ),
    );
  }
}

/// Píldora de filtro redondeada compatible con modo claro (celeste) y oscuro
/// (ámbar sobre obsidiana), con contraste automático para el texto activo.
class PadreFilterPill extends StatelessWidget {
  const PadreFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeColor,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final effectiveColor = activeColor ?? p.accent;
    final fgSelected = effectiveColor.computeLuminance() > 0.55
        ? const Color(0xFF0A0A0A)
        : Colors.white;
    final fgUnselected = p.subtitleColor;
    final borderColor = selected
        ? effectiveColor
        : (p.isDark
            ? Colors.white.withValues(alpha: 0.14)
            : p.accent.withValues(alpha: 0.18));

    return Material(
      color: selected ? effectiveColor : p.cardBg,
      shape: StadiumBorder(
        side: BorderSide(color: borderColor, width: selected ? 1.2 : 1),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? fgSelected : fgUnselected,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? fgSelected : fgUnselected,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Layout visual unificado con olas suaves superiores e inferiores, cabecera
/// con emblema académico y soporte automático para modo claro/oscuro.
class SelectorHijosLayout extends StatelessWidget {
  const SelectorHijosLayout({
    super.key,
    this.tituloHeader = 'Seleccionar hijo',
    required this.subtitulo,
    this.emblemTopIcon = Icons.school_rounded,
    this.emblemBaseIcon = Icons.menu_book_rounded,
    this.headerBadgeIcon = Icons.family_restroom_rounded,
    required this.child,
  });

  final String tituloHeader;
  final String subtitulo;
  final IconData emblemTopIcon;
  final IconData emblemBaseIcon;
  final IconData headerBadgeIcon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
            child: Column(
              children: [
                // ── Barra superior minimalista ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: p.isDark ? p.accent : p.accentDark,
                        ),
                        tooltip: 'Volver',
                      ),
                      Container(
                        width: 1,
                        height: 22,
                        color: p.isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : const Color(0xFFD5E3F0),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          tituloHeader,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 19.5,
                            fontWeight: FontWeight.w800,
                            color: p.titleColor,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 1,
                        height: 22,
                        color: p.isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : const Color(0xFFD5E3F0),
                      ),
                      const SizedBox(width: 14),
                      Icon(
                        headerBadgeIcon,
                        color: p.isDark ? p.accent : p.accentDark,
                        size: 24,
                      ),
                    ],
                  ),
                ),

                // ── Banner descriptivo ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
                  child: Row(
                    children: [
                      _SelectorEmblem(
                        topIcon: emblemTopIcon,
                        baseIcon: emblemBaseIcon,
                        accent: p.accent,
                        accentDark: p.accentDark,
                        isDark: p.isDark,
                      ),
                      const SizedBox(width: 16),
                      Container(
                        width: 1.5,
                        height: 44,
                        decoration: BoxDecoration(
                          color: p.accent.withValues(
                            alpha: p.isDark ? 0.35 : 0.30,
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          subtitulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: p.subtitleColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(child: child),
              ],
            ),
          ),
      ),
    );
  }
}

/// Cuerpo estándar con encabezado de sección, contador pill, acción opcional
/// arriba, tarjetas, footer opcional y sugerencia inferior.
class SelectorHijosListBody extends StatelessWidget {
  const SelectorHijosListBody({
    super.key,
    this.seccionTitulo = 'Mis hijos',
    this.contadorLabel,
    this.seccionIcon = Icons.family_restroom_rounded,
    this.topAction,
    required this.cards,
    this.hintTexto = 'Selecciona una tarjeta para continuar',
    this.footerWidget,
    this.onRefresh,
  });

  final String seccionTitulo;
  final String? contadorLabel;
  final IconData seccionIcon;
  final Widget? topAction;
  final List<Widget> cards;
  final String hintTexto;
  final Widget? footerWidget;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    final listView = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Row(
            children: [
              Icon(seccionIcon, size: 20, color: p.titleColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  seccionTitulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.titleColor,
                  ),
                ),
              ),
              if (contadorLabel != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: p.accent.withValues(alpha: p.isDark ? 0.30 : 0.20),
                    ),
                  ),
                  child: Text(
                    contadorLabel!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: p.isDark ? p.accent : p.accentDark,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (topAction != null) ...[
          const SizedBox(height: 8),
          topAction!,
        ],
        const SizedBox(height: 10),
        ...cards,
        if (footerWidget != null) ...[
          const SizedBox(height: 8),
          footerWidget!,
        ] else ...[
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: p.accent),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  hintTexto,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.subtitleColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );

    if (onRefresh == null) return listView;
    return RefreshIndicator(
      color: p.accent,
      onRefresh: onRefresh!,
      child: listView,
    );
  }
}

/// Tarjeta con franja vertical degradada a la izquierda, avatar circular,
/// separador sutil, nombre + pill/subtítulo + badges opcionales y chevron.
class HijoSelectorItemCard extends StatelessWidget {
  const HijoSelectorItemCard({
    super.key,
    required this.nombre,
    this.fotoUrl,
    this.inicial,
    this.avatarFallbackIcon,
    this.subtituloPill,
    this.subtituloTexto,
    this.extraBadges = const [],
    this.accentOverride,
    required this.onTap,
  });

  final String nombre;
  final String? fotoUrl;
  final String? inicial;
  final IconData? avatarFallbackIcon;
  final String? subtituloPill;
  final String? subtituloTexto;
  final List<Widget> extraBadges;
  final Color? accentOverride;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accent = accentOverride ?? p.accent;
    final accentDark = accentOverride ?? p.accentDark;
    final hasPhoto = fotoUrl != null && fotoUrl!.trim().isNotEmpty;
    final initialText = (inicial != null && inicial!.trim().isNotEmpty)
        ? inicial!.trim()[0].toUpperCase()
        : (nombre.trim().isNotEmpty ? nombre.trim()[0].toUpperCase() : '?');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withValues(alpha: p.isDark ? 0.18 : 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : accent.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: accent.withValues(
                      alpha: p.isDark ? 0.16 : 0.14,
                    ),
                    backgroundImage:
                        hasPhoto ? NetworkImage(fotoUrl!) : null,
                    child: hasPhoto
                        ? null
                        : (avatarFallbackIcon != null
                            ? Icon(
                                avatarFallbackIcon,
                                color: p.isDark ? accent : accentDark,
                                size: 24,
                              )
                            : Text(
                                initialText,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: p.isDark ? accent : accentDark,
                                ),
                              )),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    width: 1,
                    height: 40,
                    color: p.isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : const Color(0xFFDCE8F3),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: p.titleColor,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (subtituloTexto != null &&
                            subtituloTexto!.trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtituloTexto!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: p.subtitleColor,
                            ),
                          ),
                        ],
                        if (subtituloPill != null &&
                            subtituloPill!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(
                                alpha: p.isDark ? 0.14 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              subtituloPill!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.isDark
                                    ? accent.withValues(alpha: 0.92)
                                    : accentDark,
                              ),
                            ),
                          ),
                        ],
                        if (extraBadges.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: extraBadges,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(
                        alpha: p.isDark ? 0.16 : 0.12,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: p.isDark ? accent : accentDark,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill compacta para estados de pago/transporte dentro de `HijoSelectorItemCard`.
class HijoEstadoBadge extends StatelessWidget {
  const HijoEstadoBadge({
    super.key,
    required this.label,
    required this.color,
    this.conPunto = false,
  });

  final String label;
  final Color color;
  final bool conPunto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (conPunto) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta centrada para estados vacíos o de error con el mismo estilo visual.
class SelectorHijosStateCard extends StatelessWidget {
  const SelectorHijosStateCard({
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
    final p = SelectorHijosPalette.of(context);

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: p.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: p.accent.withValues(alpha: p.isDark ? 0.2 : 0.14),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: p.accent),
              const SizedBox(height: 12),
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  color: p.titleColor,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onRetry,
                  icon: Icon(Icons.refresh_rounded, color: p.accent),
                  label: Text(
                    'Reintentar',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: p.accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectorEmblem extends StatelessWidget {
  const _SelectorEmblem({
    required this.topIcon,
    required this.baseIcon,
    required this.accent,
    required this.accentDark,
    required this.isDark,
  });

  final IconData topIcon;
  final IconData baseIcon;
  final Color accent;
  final Color accentDark;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(
        topIcon,
        size: 30,
        color: isDark ? accent : accentDark,
      ),
    );
  }
}

class _TopWavePainter extends CustomPainter {
  _TopWavePainter({required this.accent, required this.isDark});
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final washPaint = Paint()
      ..color = accent.withValues(alpha: isDark ? 0.06 : 0.09)
      ..style = PaintingStyle.fill;

    final pathCorner = Path()
      ..lineTo(0, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.16,
        size.height * 0.84,
        size.width * 0.30,
        size.height * 0.44,
      )
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.18,
        size.width * 0.46,
        0,
      )
      ..close();

    canvas.drawPath(pathCorner, washPaint);
  }

  @override
  bool shouldRepaint(covariant _TopWavePainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.isDark != isDark;
}

class _BottomWavePainter extends CustomPainter {
  _BottomWavePainter({required this.accent, required this.isDark});
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final backPaint = Paint()
      ..color = accent.withValues(alpha: isDark ? 0.035 : 0.045)
      ..style = PaintingStyle.fill;

    final frontPaint = Paint()
      ..color = accent.withValues(alpha: isDark ? 0.06 : 0.08)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = accent.withValues(alpha: isDark ? 0.08 : 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final pathBack = Path()
      ..moveTo(0, size.height * 0.90)
      ..quadraticBezierTo(
        size.width * 0.40,
        size.height * 0.82,
        size.width * 0.72,
        size.height * 0.42,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.22,
        size.width,
        size.height * 0.16,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final pathFront = Path()
      ..moveTo(size.width * 0.14, size.height)
      ..quadraticBezierTo(
        size.width * 0.56,
        size.height * 0.66,
        size.width,
        size.height * 0.36,
      )
      ..lineTo(size.width, size.height)
      ..close();

    final hairline = Path()
      ..moveTo(size.width * 0.34, size.height)
      ..quadraticBezierTo(
        size.width * 0.64,
        size.height * 0.70,
        size.width,
        size.height * 0.54,
      );

    canvas.drawPath(pathBack, backPaint);
    canvas.drawPath(pathFront, frontPaint);
    canvas.drawPath(hairline, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _BottomWavePainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.isDark != isDark;
}
