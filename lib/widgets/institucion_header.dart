import 'package:flutter/material.dart';

/// Header institucional compartido para el AppBar de Padre, Docente y Estudiante.
/// Usa `FittedBox(fit: BoxFit.scaleDown)` para que el texto completo
/// "UNIDAD EDUCATIVA PARTICULAR" se ajuste automáticamente sin cortarse con `...`.
class InstitucionHeader extends StatelessWidget {
  const InstitucionHeader({super.key});

  // Azul de marca fijo (mismo tono que la franja superior y el sitio web),
  // no theme.colorScheme.primary — así el texto queda igual en claro y oscuro.
  static const _azulMarca = Color(0xFF0288D1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: 34,
          height: 34,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _azulMarca.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: _azulMarca,
              size: 19,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RichText(
                  maxLines: 1,
                  softWrap: false,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      color: theme.colorScheme.onSurface,
                    ),
                    children: const [
                      TextSpan(text: 'UNIDAD EDUCATIVA '),
                      TextSpan(
                        text: 'PARTICULAR',
                        style: TextStyle(color: _azulMarca),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'LA VOZ DE CRISTO',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
