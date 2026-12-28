import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../models/libreta_escolar.dart';

const Map<String, String> _subtitulosNivel = {
  'inicial': 'Educación Inicial en Familia Comunitaria',
  'primaria': 'Educación Primaria Comunitaria Vocacional',
  'secundaria': 'Educación Secundaria Comunitaria Productiva',
};

const List<({String titulo, String descripcion, Color color})> _camposInicial =
    [
  (
    titulo: 'COMUNIDAD Y SOCIEDAD',
    descripcion:
        'Desarrollo de la comunicación, lenguajes y artes (música, artes plásticas y visuales, ciencias sociales-recreación).',
    color: Color(0xFFEC4899),
  ),
  (
    titulo: 'CIENCIA TECNOLOGÍA Y PRODUCCIÓN',
    descripcion:
        'Desarrollo del conocimiento y de la producción (matemática-técnica tecnológica).',
    color: Color(0xFF3B82F6),
  ),
  (
    titulo: 'VIDA TIERRA TERRITORIO',
    descripcion: 'Desarrollo bio sicomotriz (ciencias naturales).',
    color: Color(0xFF10B981),
  ),
  (
    titulo: 'COSMOS Y PENSAMIENTO',
    descripcion: 'Desarrollo socio cultural, afectivo y espiritual.',
    color: Color(0xFFF59E0B),
  ),
];

const List<({String codigo, String label, String rango, Color color})>
    _rangosValoracion = [
  (
    codigo: 'ED',
    label: 'En desarrollo',
    rango: 'Hasta 50',
    color: Color(0xFFEF4444),
  ),
  (
    codigo: 'DA',
    label: 'Desarrollo aceptable',
    rango: '51 - 68',
    color: Color(0xFFF59E0B),
  ),
  (
    codigo: 'DO',
    label: 'Desarrollo óptimo',
    rango: '69 - 84',
    color: Color(0xFF3B82F6),
  ),
  (
    codigo: 'DP',
    label: 'Desarrollo pleno',
    rango: '85 - 100',
    color: Color(0xFF10B981),
  ),
];

Color _getCampoColor(String titulo) {
  final upper = titulo.toUpperCase();
  if (upper.contains('COMUNIDAD')) return const Color(0xFFEC4899);
  if (upper.contains('CIENCIA')) return const Color(0xFF3B82F6);
  if (upper.contains('VIDA')) return const Color(0xFF10B981);
  if (upper.contains('COSMOS')) return const Color(0xFFF59E0B);
  return const Color(0xFF6366F1);
}

Color _getNotaColor(double nota) {
  if (nota >= 85) return const Color(0xFF10B981);
  if (nota >= 69) return const Color(0xFF3B82F6);
  if (nota >= 51) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

/// Vista principal tipo Libreta Escolar Electrónica para padres (Inicial,
/// Primaria y Secundaria). Replica en Flutter móvil `VistaLibretaEscolar.tsx`
/// del portal web usando la paleta dual celeste (claro) / ámbar (oscuro).
class VistaLibretaEscolar extends StatefulWidget {
  const VistaLibretaEscolar({
    super.key,
    required this.libreta,
    required this.onVerDetalle,
    this.onDescargarPdf,
    this.descargandoPdf = false,
  });

  final LibretaEscolarData libreta;
  final VoidCallback onVerDetalle;
  final VoidCallback? onDescargarPdf;
  final bool descargandoPdf;

  @override
  State<VistaLibretaEscolar> createState() => _VistaLibretaEscolarState();
}

class _VistaLibretaEscolarState extends State<VistaLibretaEscolar> {
  bool _verCamposInicial = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final primaryEnd =
        isDark ? AppColors.darkPrimaryVariant : AppColors.lightPrimaryVariant;
    final onPrimary = isDark ? const Color(0xFF07162A) : Colors.white;
    final borderLine = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.black.withValues(alpha: 0.09);
    final subHeadBg = isDark
        ? Colors.white.withValues(alpha: 0.035)
        : primary.withValues(alpha: 0.045);

    final libreta = widget.libreta;
    final esInicial = libreta.esInicial;
    final textoPromocion =
        esInicial ? libreta.informeAnual : libreta.informePromocion;
    final esRetenido = textoPromocion != null &&
        textoPromocion.toLowerCase().contains('retenido');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ══ TARJETA PRINCIPAL: LIBRETA ESCOLAR ELECTRÓNICA ══
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: isDark ? const Color(0xFF14161C) : Colors.white,
            border: Border.all(
              color: primary.withValues(alpha: isDark ? 0.28 : 0.22),
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.35)
                    : primary.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Franja superior de marca (4 px)
              Container(
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [primary, primaryEnd]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── 1. Encabezado institucional ──
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(13),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [primary, primaryEnd],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: primary.withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.auto_stories_rounded,
                            color: onPrimary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Libreta Escolar Electrónica',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _subtitulosNivel[libreta.nivelTipo] ??
                                    _subtitulosNivel['secundaria']!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                '81480256 - LA VOZ DE CRISTO · Distrito Potosí · Dependencia Privada',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.55),
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // ── 2. Rangos de Valoración (2×2 compacto) ──
                    _RangosValoracionGrid(
                      esInicial: esInicial,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 14),

                    // ── 3. Datos del estudiante ──
                    _DatosEstudianteCard(
                      libreta: libreta,
                      primary: primary,
                      borderLine: borderLine,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 12),

                    // ── 4. Banner oficial ──
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: subHeadBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderLine),
                      ),
                      child: const Text(
                        'Evaluación (Ser, Saber, Hacer y Decidir)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.25,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── 5. Contenido: Inicial o Primaria/Secundaria ──
                    if (esInicial)
                      _buildContenidoInicial(
                        context,
                        libreta: libreta,
                        primary: primary,
                        borderLine: borderLine,
                        subHeadBg: subHeadBg,
                        isDark: isDark,
                      )
                    else
                      _buildContenidoCuantitativo(
                        context,
                        libreta: libreta,
                        primary: primary,
                        borderLine: borderLine,
                        isDark: isDark,
                      ),

                    const SizedBox(height: 16),
                    Divider(height: 1, color: borderLine),
                    const SizedBox(height: 14),

                    // ── 6. Pie: Informe de promoción / anual ──
                    Text(
                      esInicial
                          ? 'Informe anual del proceso educativo:'
                          : 'Informe de Promoción:',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _PromocionChip(
                      texto: textoPromocion,
                      esRetenido: esRetenido,
                      borderLine: borderLine,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 14),

                    // Botones de acción
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: widget.onVerDetalle,
                          icon: const Icon(Icons.insights_rounded, size: 18),
                          label: Text(
                            esInicial
                                ? 'Ver indicadores en detalle'
                                : 'Ver notas por dimensión',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primary,
                            side: BorderSide(
                              color: primary.withValues(alpha: 0.55),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        if (widget.onDescargarPdf != null) ...[
                          const SizedBox(height: 10),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                colors: [primary, primaryEnd],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: widget.descargandoPdf
                                    ? null
                                    : widget.onDescargarPdf,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (widget.descargandoPdf)
                                        SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: onPrimary,
                                          ),
                                        )
                                      else
                                        Icon(
                                          Icons.picture_as_pdf_rounded,
                                          size: 18,
                                          color: onPrimary,
                                        ),
                                      const SizedBox(width: 8),
                                      Text(
                                        widget.descargandoPdf
                                            ? 'Generando...'
                                            : 'Descargar PDF',
                                        style: TextStyle(
                                          color: onPrimary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ══ SECCIÓN SECUNDARIA: ÁREAS DE APOYO COMPLEMENTARIAS ══
        if (libreta.materiasApoyo.isNotEmpty) ...[
          const SizedBox(height: 16),
          _MateriasApoyoCard(
            materiasApoyo: libreta.materiasApoyo,
            primary: primary,
            borderLine: borderLine,
            isDark: isDark,
          ),
        ],
      ],
    );
  }

  Widget _buildContenidoInicial(
    BuildContext context, {
    required LibretaEscolarData libreta,
    required Color primary,
    required Color borderLine,
    required Color subHeadBg,
    required bool isDark,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Acordeón de 4 Campos de Saberes y Conocimientos
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderLine),
            color: isDark
                ? Colors.white.withValues(alpha: 0.025)
                : primary.withValues(alpha: 0.025),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              InkWell(
                onTap: () =>
                    setState(() => _verCamposInicial = !_verCamposInicial),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Campos de Saberes y Conocimientos (4)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        _verCamposInicial
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 20,
                        color: primary,
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 220),
                crossFadeState: _verCamposInicial
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    Divider(height: 1, color: borderLine),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: _camposInicial.map((campo) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.only(left: 10),
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: campo.color,
                                    width: 3,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    campo.titulo,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    campo.descripcion,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      height: 1.35,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.65),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3 trimestres cualitativos
        for (final tri in const [1, 2, 3]) ...[
          _TrimestreInicialCard(
            etiqueta: tri == 1
                ? '1er. Trimestre'
                : (tri == 2 ? '2do. Trimestre' : '3er. Trimestre'),
            texto: (libreta.informes[tri] ?? '').trim(),
            borderLine: borderLine,
            subHeadBg: subHeadBg,
            isDark: isDark,
          ),
          if (tri < 3) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildContenidoCuantitativo(
    BuildContext context, {
    required LibretaEscolarData libreta,
    required Color primary,
    required Color borderLine,
    required bool isDark,
  }) {
    final theme = Theme.of(context);
    if (libreta.camposAgrupados.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderLine),
        ),
        child: Text(
          'No hay áreas curriculares registradas para este grado',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var gIdx = 0; gIdx < libreta.camposAgrupados.length; gIdx++) ...[
          _CampoGrupoCard(
            grupo: libreta.camposAgrupados[gIdx],
            primary: primary,
            borderLine: borderLine,
            isDark: isDark,
          ),
          if (gIdx < libreta.camposAgrupados.length - 1)
            const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _RangosValoracionGrid extends StatelessWidget {
  const _RangosValoracionGrid({
    required this.esInicial,
    required this.isDark,
  });

  final bool esInicial;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget buildChip(({String codigo, String label, String rango, Color color}) rv) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: rv.color.withValues(alpha: isDark ? 0.14 : 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: rv.color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Text(
              rv.codigo,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: rv.color,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                esInicial ? rv.label : rv.rango,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: buildChip(_rangosValoracion[0])),
            const SizedBox(width: 8),
            Expanded(child: buildChip(_rangosValoracion[1])),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: buildChip(_rangosValoracion[2])),
            const SizedBox(width: 8),
            Expanded(child: buildChip(_rangosValoracion[3])),
          ],
        ),
      ],
    );
  }
}

class _DatosEstudianteCard extends StatelessWidget {
  const _DatosEstudianteCard({
    required this.libreta,
    required this.primary,
    required this.borderLine,
    required this.isDark,
  });

  final LibretaEscolarData libreta;
  final Color primary;
  final Color borderLine;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.03)
            : primary.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DatoEst(
            label: 'Apellidos y Nombres',
            value: libreta.nombreCompleto,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DatoEst(
                  label: 'Código RUDE',
                  value: libreta.codigoRude,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DatoEst(
                  label: 'Año de Escolaridad',
                  value: libreta.anioEscolaridad,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _DatoEst(label: 'Turno', value: libreta.turno)),
              const SizedBox(width: 10),
              Expanded(
                child: _DatoEst(label: 'Gestión', value: libreta.gestion),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DatoEst extends StatelessWidget {
  const _DatoEst({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value.trim().isNotEmpty ? value : '—',
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _CampoGrupoCard extends StatelessWidget {
  const _CampoGrupoCard({
    required this.grupo,
    required this.primary,
    required this.borderLine,
    required this.isDark,
  });

  final CampoLibretaGrupo grupo;
  final Color primary;
  final Color borderLine;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final campoColor = _getCampoColor(grupo.titulo);
    final areaLabel = grupo.materias.length == 1 ? 'área' : 'áreas';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderLine),
        color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.white,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: campoColor),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: campoColor.withValues(
                        alpha: isDark ? 0.14 : 0.08,
                      ),
                      border: Border(bottom: BorderSide(color: borderLine)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            grupo.titulo,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.25,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${grupo.materias.length} $areaLabel',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < grupo.materias.length; i++) ...[
                    _MateriaLibretaRow(
                      materia: grupo.materias[i],
                      primary: primary,
                      borderLine: borderLine,
                      isDark: isDark,
                    ),
                    if (i < grupo.materias.length - 1)
                      Divider(height: 1, color: borderLine),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MateriaLibretaRow extends StatelessWidget {
  const _MateriaLibretaRow({
    required this.materia,
    required this.primary,
    required this.borderLine,
    required this.isDark,
  });

  final MateriaLibretaItem materia;
  final Color primary;
  final Color borderLine;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final componentes = materia.fusion?.componentes ?? const [];
    final esCombinada = componentes.isNotEmpty;
    final avisoIncompleto = materia.fusion?.avisoIncompleto;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Nivel 1: nombre + combinada / warning a la izq, Prom. Anual a la der
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          materia.nombre,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        if (esCombinada)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: primary.withValues(
                                alpha: isDark ? 0.18 : 0.1,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: primary.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              'Combinada',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (avisoIncompleto != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        avisoIncompleto,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'PROM. ANUAL',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _NotaPill(
                    valor: materia.promedioNumeral,
                    tieneNota: materia.tieneTodos,
                    isDark: isDark,
                    destacado: true,
                  ),
                  const SizedBox(height: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 104),
                    child: Text(
                      materia.promedioLiteral,
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: materia.tieneTodos
                            ? theme.colorScheme.onSurface
                                .withValues(alpha: 0.65)
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.32),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Nivel 2: 3 trimestres iguales
          Row(
            children: [
              Expanded(
                child: _TrimestreBox(
                  label: '1er. Trim.',
                  valor: materia.t1,
                  tieneNota: materia.tiene1,
                  primary: primary,
                  borderLine: borderLine,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _TrimestreBox(
                  label: '2do. Trim.',
                  valor: materia.t2,
                  tieneNota: materia.tiene2,
                  primary: primary,
                  borderLine: borderLine,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _TrimestreBox(
                  label: '3er. Trim.',
                  valor: materia.t3,
                  tieneNota: materia.tiene3,
                  primary: primary,
                  borderLine: borderLine,
                  isDark: isDark,
                ),
              ),
            ],
          ),

          // Nivel 3: desglose de componentes si la materia es combinada
          if (esCombinada) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.025)
                    : primary.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: borderLine,
                ),
              ),
              child: Column(
                children: [
                  for (var cIdx = 0; cIdx < componentes.length; cIdx++) ...[
                    _ComponenteFusionRow(
                      comp: componentes[cIdx],
                      isDark: isDark,
                    ),
                    if (cIdx < componentes.length - 1) ...[
                      const SizedBox(height: 6),
                      Divider(height: 1, color: borderLine),
                      const SizedBox(height: 6),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrimestreBox extends StatelessWidget {
  const _TrimestreBox({
    required this.label,
    required this.valor,
    required this.tieneNota,
    required this.primary,
    required this.borderLine,
    required this.isDark,
  });

  final String label;
  final double valor;
  final bool tieneNota;
  final Color primary;
  final Color borderLine;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.03)
            : primary.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderLine),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
            ),
          ),
          const SizedBox(height: 4),
          _NotaPill(valor: valor, tieneNota: tieneNota, isDark: isDark),
        ],
      ),
    );
  }
}

class _NotaPill extends StatelessWidget {
  const _NotaPill({
    required this.valor,
    required this.tieneNota,
    required this.isDark,
    this.destacado = false,
  });

  final double valor;
  final bool tieneNota;
  final bool isDark;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!tieneNota) {
      return SizedBox(
        height: destacado ? 28 : 24,
        child: Center(
          child: Text(
            '0',
            style: TextStyle(
              fontSize: destacado ? 13.5 : 12.5,
              fontWeight: destacado ? FontWeight.w600 : FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.28),
            ),
          ),
        ),
      );
    }

    final color = _getNotaColor(valor);
    return Container(
      constraints: BoxConstraints(minWidth: destacado ? 44 : 38),
      height: destacado ? 28 : 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: destacado ? (isDark ? 0.26 : 0.16) : (isDark ? 0.16 : 0.10),
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: destacado ? 0.45 : 0.28),
        ),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          formatNota(valor),
          style: TextStyle(
            color: isDark ? Color.lerp(color, Colors.white, 0.2) : color,
            fontSize: destacado ? 13.5 : 12.5,
            fontWeight: destacado ? FontWeight.w800 : FontWeight.w700,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _ComponenteFusionRow extends StatelessWidget {
  const _ComponenteFusionRow({required this.comp, required this.isDark});

  final MateriaFusionComponente comp;
  final bool isDark;

  Widget _celdaNota(BuildContext context, double? nota) {
    final theme = Theme.of(context);
    if (nota == null) {
      return Text(
        '—',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11.5,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
        ),
      );
    }
    final color = _getNotaColor(nota);
    return Text(
      formatNota(nota),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: isDark ? Color.lerp(color, Colors.white, 0.18) : color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          children: [
            Icon(
              Icons.subdirectory_arrow_right_rounded,
              size: 14,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                comp.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.8,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${formatNota(comp.porcentaje)}%',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(child: _celdaNota(context, comp.t1)),
            const SizedBox(width: 6),
            Expanded(child: _celdaNota(context, comp.t2)),
            const SizedBox(width: 6),
            Expanded(child: _celdaNota(context, comp.t3)),
          ],
        ),
      ],
    );
  }
}

class _TrimestreInicialCard extends StatelessWidget {
  const _TrimestreInicialCard({
    required this.etiqueta,
    required this.texto,
    required this.borderLine,
    required this.subHeadBg,
    required this.isDark,
  });

  final String etiqueta;
  final String texto;
  final Color borderLine;
  final Color subHeadBg;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final publicado = texto.isNotEmpty;
    final badgeColor =
        publicado ? const Color(0xFF10B981) : const Color(0xFF9CA3AF);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderLine),
        color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.white,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: subHeadBg,
              border: Border(bottom: BorderSide(color: borderLine)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    etiqueta,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    publicado ? 'Publicado' : 'Pendiente',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: publicado
                          ? const Color(0xFF10B981)
                          : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: publicado
                ? Text(
                    texto.toUpperCase(),
                    textAlign: TextAlign.justify,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.55,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      children: [
                        Icon(
                          Icons.hourglass_empty_rounded,
                          size: 22,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.35),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sin informe publicado aún',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PromocionChip extends StatelessWidget {
  const _PromocionChip({
    required this.texto,
    required this.esRetenido,
    required this.borderLine,
    required this.isDark,
  });

  final String? texto;
  final bool esRetenido;
  final Color borderLine;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tieneTexto = texto != null && texto!.trim().isNotEmpty;
    if (!tieneTexto) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderLine),
        ),
        child: Row(
          children: [
            Icon(
              Icons.hourglass_empty_rounded,
              size: 16,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Gestión en curso (pendiente de cierre de los 3 trimestres)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final color =
        esRetenido ? const Color(0xFFEF4444) : const Color(0xFF10B981);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            esRetenido
                ? Icons.cancel_rounded
                : Icons.check_circle_rounded,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto!.trim(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MateriasApoyoCard extends StatelessWidget {
  const _MateriasApoyoCard({
    required this.materiasApoyo,
    required this.primary,
    required this.borderLine,
    required this.isDark,
  });

  final List<MateriaApoyoItem> materiasApoyo;
  final Color primary;
  final Color borderLine;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderLine),
        color: isDark ? Colors.white.withValues(alpha: 0.025) : Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Áreas de Apoyo Complementarias',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: primary.withValues(alpha: 0.28)),
            ),
            child: Text(
              'Visible solo en plataforma · No incluida en libreta oficial',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: borderLine),
          const SizedBox(height: 12),
          for (var i = 0; i < materiasApoyo.length; i++) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderLine),
                color: isDark
                    ? Colors.white.withValues(alpha: 0.02)
                    : const Color(0xFFFAFAFA),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              materiasApoyo[i].nombre,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (materiasApoyo[i].campo.trim().isNotEmpty)
                              Text(
                                materiasApoyo[i].campo,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.58),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Prom.',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          materiasApoyo[i].tieneTodos
                              ? _NotaPill(
                                  valor: materiasApoyo[i].promedioNumeral,
                                  tieneNota: true,
                                  isDark: isDark,
                                  destacado: true,
                                )
                              : Text(
                                  '_ _ _',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _TrimestreBox(
                          label: '1er. Trim.',
                          valor: materiasApoyo[i].t1,
                          tieneNota: materiasApoyo[i].tiene1,
                          primary: primary,
                          borderLine: borderLine,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _TrimestreBox(
                          label: '2do. Trim.',
                          valor: materiasApoyo[i].t2,
                          tieneNota: materiasApoyo[i].tiene2,
                          primary: primary,
                          borderLine: borderLine,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _TrimestreBox(
                          label: '3er. Trim.',
                          valor: materiasApoyo[i].t3,
                          tieneNota: materiasApoyo[i].tiene3,
                          primary: primary,
                          borderLine: borderLine,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (i < materiasApoyo.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
