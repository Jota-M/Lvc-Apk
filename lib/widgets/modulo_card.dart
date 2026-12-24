import 'package:flutter/material.dart';

/// Estilo visual de `ModuloCard`.
/// - `pastel`: degradado pastel suave en claro / brillo tinted en oscuro.
/// - `obsidian`: superficie oscura con destello radial en la esquina e ícono
///   circular sólido vibrante (y versión limpia blanca con destello en claro).
enum ModuloCardStyle { pastel, obsidian }

/// Card de módulo del grid compartida por Padre, Docente y Estudiante.
class ModuloCard extends StatelessWidget {
  const ModuloCard({
    super.key,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    this.badgeText,
    this.badgeColor,
    this.style = ModuloCardStyle.pastel,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final String? badgeText;
  final Color? badgeColor;
  final ModuloCardStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return style == ModuloCardStyle.obsidian
        ? _buildObsidian(context)
        : _buildPastel(context);
  }

  Widget _buildObsidian(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activo = onTap != null;
    final fg = activo
        ? color
        : theme.colorScheme.onSurface.withValues(alpha: 0.35);
    final effectiveBadgeColor = badgeColor ?? fg;
    final hasBadge = badgeText != null && badgeText!.trim().isNotEmpty;
    final iconColor = isDark ? Color.lerp(fg, Colors.white, 0.22)! : fg;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: fg.withValues(alpha: isDark ? 0.16 : 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF15191D), Color(0xFF0D1013)]
                  : const [Colors.white, Color(0xFFF7FAFD)],
            ),
            border: Border.all(
              color: fg.withValues(alpha: isDark ? 0.50 : 0.36),
              width: 1.35,
            ),
          ),
          child: Stack(
            children: [
              // Resplandor radial centrado detrás del ícono protagonista
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.25),
                        radius: 0.95,
                        colors: [
                          fg.withValues(alpha: isDark ? 0.22 : 0.14),
                          fg.withValues(alpha: 0.04),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.52, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  splashColor: fg.withValues(alpha: 0.14),
                  highlightColor: fg.withValues(alpha: 0.06),
                  onTap: onTap,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Ícono protagonista centrado
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(13),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  fg.withValues(alpha: isDark ? 0.28 : 0.18),
                                  fg.withValues(alpha: isDark ? 0.12 : 0.08),
                                ],
                              ),
                              border: Border.all(
                                color: fg.withValues(
                                  alpha: isDark ? 0.50 : 0.32,
                                ),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: fg.withValues(
                                    alpha: isDark ? 0.28 : 0.20,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Icon(icon, color: iconColor, size: 22),
                          ),
                          const SizedBox(height: 6),

                          // Título centrado
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              height: 1.15,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),

                          // Subtítulo centrado
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.8,
                              height: 1.15,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: isDark ? 0.62 : 0.60,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Pill de estado flotante en la esquina superior derecha
              if (hasBadge)
                Positioned(
                  top: 7,
                  right: 7,
                  child: IgnorePointer(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 96),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: effectiveBadgeColor.withValues(
                              alpha: isDark ? 0.18 : 0.13,
                            ),
                            border: Border.all(
                              color: effectiveBadgeColor.withValues(
                                alpha: isDark ? 0.44 : 0.28,
                              ),
                            ),
                          ),
                          child: Text(
                            badgeText!,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Color.lerp(
                                      effectiveBadgeColor,
                                      Colors.white,
                                      0.42,
                                    )
                                  : Color.lerp(
                                      effectiveBadgeColor,
                                      Colors.black,
                                      0.32,
                                    ),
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
      ),
    );
  }

  Widget _buildPastel(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activo = onTap != null;
    final fg = activo
        ? color
        : theme.colorScheme.onSurface.withValues(alpha: 0.35);
    final effectiveBadgeColor = badgeColor ?? fg;
    final hasBadge = badgeText != null && badgeText!.trim().isNotEmpty;

    final BoxDecoration cardDecoration;
    if (isDark) {
      cardDecoration = BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(fg.withValues(alpha: 0.18), const Color(0xFF14161C)),
            Color.alphaBlend(fg.withValues(alpha: 0.06), const Color(0xFF101218)),
          ],
        ),
        border: Border.all(
          color: fg.withValues(alpha: 0.28),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      );
    } else {
      cardDecoration = BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(fg.withValues(alpha: 0.05), Colors.white),
            Color.alphaBlend(fg.withValues(alpha: 0.16), Colors.white),
          ],
        ),
        border: Border.all(
          color: Color.alphaBlend(fg.withValues(alpha: 0.22), Colors.white),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: fg.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      );
    }

    return DecoratedBox(
      decoration: cardDecoration,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          splashColor: fg.withValues(alpha: 0.12),
          highlightColor: fg.withValues(alpha: 0.06),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fila superior: ícono circular + badge de estado opcional
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fg.withValues(alpha: isDark ? 0.22 : 0.16),
                        border: Border.all(
                          color: fg.withValues(alpha: isDark ? 0.32 : 0.10),
                        ),
                      ),
                      child: Icon(icon, color: fg, size: 21),
                    ),
                    const SizedBox(width: 8),
                    if (hasBadge)
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: effectiveBadgeColor.withValues(
                                  alpha: isDark ? 0.22 : 0.15,
                                ),
                                border: isDark
                                    ? Border.all(
                                        color: effectiveBadgeColor.withValues(
                                          alpha: 0.35,
                                        ),
                                      )
                                    : null,
                              ),
                              child: Text(
                                badgeText!,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Color.lerp(
                                          effectiveBadgeColor,
                                          Colors.white,
                                          0.45,
                                        )
                                      : Color.lerp(
                                          effectiveBadgeColor,
                                          Colors.black,
                                          0.32,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const Spacer(),

                // Título
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),

                // Fila inferior: subtítulo + botón circular con flecha
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.25,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: isDark ? 0.65 : 0.58,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
                            ? fg.withValues(alpha: 0.16)
                            : Colors.white.withValues(alpha: 0.92),
                        border: Border.all(
                          color: fg.withValues(alpha: isDark ? 0.30 : 0.12),
                        ),
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: fg.withValues(alpha: 0.14),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
