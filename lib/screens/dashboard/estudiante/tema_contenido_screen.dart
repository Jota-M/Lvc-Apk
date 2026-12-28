import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/tema_contenido.dart';
import '../../../providers/materiales_provider.dart';
import '../../../services/estudiante_service.dart';
import 'materiales_por_tema_screen.dart';
import 'quiz_section.dart';
import 'widgets/estudiante_module_ui.dart';

const Map<String, Map<String, dynamic>> _estadosProgreso = {
  'no_iniciado': {
    'label': 'No iniciado',
    'icon': Icons.radio_button_unchecked_rounded,
    'color': Color(0xFF9CA3AF),
  },
  'en_progreso': {
    'label': 'En progreso',
    'icon': Icons.autorenew_rounded,
    'color': Color(0xFF3B82F6),
  },
  'revisando': {
    'label': 'Revisando',
    'icon': Icons.rate_review_outlined,
    'color': Color(0xFFF59E0B),
  },
  'completado': {
    'label': 'Completado',
    'icon': Icons.check_circle_rounded,
    'color': Color(0xFF10B981),
  },
};

class TemaContenidoScreen extends ConsumerStatefulWidget {
  const TemaContenidoScreen({
    super.key,
    required this.temaId,
    required this.temaTituloFallback,
    required this.asignacionDocenteId,
    required this.materialesDisponibles,
    this.estadoProgresoInicial = 'no_iniciado',
    this.gradoMateriaId,
  });

  final int temaId;
  final String temaTituloFallback;
  final int asignacionDocenteId;
  final int materialesDisponibles;
  final String estadoProgresoInicial;
  final int? gradoMateriaId;

  @override
  ConsumerState<TemaContenidoScreen> createState() =>
      _TemaContenidoScreenState();
}

class _TemaContenidoScreenState extends ConsumerState<TemaContenidoScreen> {
  late Future<TemaContenido> _futureContenido;
  late String _estado;
  bool _marcando = false;
  bool _yaAutoMarcado = false;

  @override
  void initState() {
    super.initState();
    _estado = widget.estadoProgresoInicial;
    _futureContenido = EstudianteService.contenidoTema(widget.temaId);
  }

  void _invalidarTemario() {
    if (widget.gradoMateriaId != null) {
      ref.invalidate(temarioProvider(widget.gradoMateriaId!));
    }
  }

  void _autoMarcarEnProgreso() {
    if (_yaAutoMarcado) return;
    _yaAutoMarcado = true;
    if (_estado == 'no_iniciado') {
      EstudianteService.actualizarProgreso(
        widget.temaId,
        estado: 'en_progreso',
        porcentajeAvance: 10,
      ).catchError((_) {});
      if (mounted) setState(() => _estado = 'en_progreso');
      _invalidarTemario();
    }
  }

  Future<void> _marcar(String nuevoEstado, double porcentaje) async {
    setState(() => _marcando = true);
    try {
      await EstudianteService.actualizarProgreso(
        widget.temaId,
        estado: nuevoEstado,
        porcentajeAvance: porcentaje,
      );
      if (mounted) setState(() => _estado = nuevoEstado);
      _invalidarTemario();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo actualizar el progreso.')),
        );
      }
    } finally {
      if (mounted) setState(() => _marcando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final info = _estadosProgreso[_estado] ?? _estadosProgreso['no_iniciado']!;
    final completado = _estado == 'completado';

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.temaTituloFallback,
                subtitulo: 'Contenido del tema',
                trailingIcon: Icons.auto_stories_rounded,
              ),
              Expanded(
                child: FutureBuilder<TemaContenido>(
                  future: _futureContenido,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(color: p.accent),
                      );
                    }
                    if (snapshot.hasError) {
                      final esPermiso = snapshot.error.toString().contains('403');
                      return SelectorHijosStateCard(
                        icon: esPermiso
                            ? Icons.lock_outline_rounded
                            : Icons.error_outline_rounded,
                        mensaje: esPermiso
                            ? 'No tenés permiso para ver el contenido del curso. Pedile al administrador que habilite "tema.leer" para el rol Estudiante.'
                            : 'No se pudo cargar el contenido: ${snapshot.error}',
                      );
                    }

                    // El contenido cargó bien: recién ahí consideramos que el
                    // estudiante "empezó a leer" y disparamos el auto-marcado.
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _autoMarcarEnProgreso(),
                    );

                    final tema = snapshot.data!;
                    final tieneContenido = tema.contenido != null &&
                        tema.contenido!.trim().isNotEmpty;

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      children: [
                        // ── Cabecera del tema ──
                        EstudianteSurfaceCard(
                          highlighted: true,
                          accentOverride: info['color'] as Color,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Unidad ${tema.numeroUnidad} · ${tema.unidadTitulo}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: p.subtitleColor,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${tema.numeroTema}. ${tema.titulo}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                  color: p.titleColor,
                                  letterSpacing: -0.3,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 7,
                                runSpacing: 6,
                                children: [
                                  if (tema.nivelDificultad != null)
                                    EstudianteBadgePill(
                                      label: tema.nivelDificultad!,
                                      color: p.accent,
                                    ),
                                  if (tema.duracionEstimada != null)
                                    EstudianteBadgePill(
                                      label: '${tema.duracionEstimada} min',
                                      icon: Icons.schedule_rounded,
                                      color: p.subtitleColor,
                                    ),
                                  EstudianteBadgePill(
                                    label: info['label'] as String,
                                    color: info['color'] as Color,
                                    icon: info['icon'] as IconData,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // ── Contenido Markdown ──
                        EstudianteSurfaceCard(
                          borderRadius: 20,
                          padding: const EdgeInsets.all(18),
                          child: tieneContenido
                              ? MarkdownBody(
                                  data: tema.contenido!,
                                  selectable: true,
                                  styleSheet: MarkdownStyleSheet(
                                    p: TextStyle(
                                      fontSize: 14.8,
                                      height: 1.58,
                                      color: p.titleColor,
                                    ),
                                    h1: TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                      color: p.titleColor,
                                    ),
                                    h2: TextStyle(
                                      fontSize: 18.5,
                                      fontWeight: FontWeight.w800,
                                      color: p.titleColor,
                                    ),
                                    h3: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: p.titleColor,
                                    ),
                                    listBullet: TextStyle(
                                      fontSize: 14.8,
                                      color: p.accent,
                                    ),
                                    code: TextStyle(
                                      fontSize: 13.2,
                                      color: p.titleColor,
                                      backgroundColor: p.isDark
                                          ? Colors.white
                                              .withValues(alpha: 0.08)
                                          : const Color(0xFFF1F5F9),
                                      fontFamily: 'monospace',
                                    ),
                                    blockquotePadding: const EdgeInsets.all(12),
                                    blockquoteDecoration: BoxDecoration(
                                      color: p.accent.withValues(
                                        alpha: p.isDark ? 0.12 : 0.07,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border(
                                        left: BorderSide(
                                          color: p.accent,
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  child: Text(
                                    'El docente todavía no agregó contenido a este tema.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: p.subtitleColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                        ),

                        // ── Quiz de repaso ──
                        QuizSection(temaId: widget.temaId),

                        // ── Materiales del tema ──
                        if (widget.materialesDisponibles > 0) ...[
                          const SizedBox(height: 12),
                          EstudianteSurfaceCard(
                            padding: const EdgeInsets.all(14),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MaterialesPorTemaScreen(
                                  asignacionDocenteId:
                                      widget.asignacionDocenteId,
                                  temaId: widget.temaId,
                                  temaTitulo: widget.temaTituloFallback,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                EstudianteIconBox(
                                  icon: Icons.folder_open_rounded,
                                  color: const Color(0xFFF97316),
                                  size: 40,
                                  iconSize: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Materiales del tema',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.2,
                                          color: p.titleColor,
                                        ),
                                      ),
                                      Text(
                                        '${widget.materialesDisponibles} recurso${widget.materialesDisponibles == 1 ? '' : 's'} disponible${widget.materialesDisponibles == 1 ? '' : 's'}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: p.subtitleColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const EstudianteChevronCircle(
                                  color: Color(0xFFF97316),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // ── Marcar progreso ──
                        EstudianteSurfaceCard(
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: p.titleColor,
                                    side: BorderSide(
                                      color: p.isDark
                                          ? Colors.white.withValues(alpha: 0.18)
                                          : p.accent.withValues(alpha: 0.25),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _marcando || completado
                                      ? null
                                      : () => _marcar('revisando', 75),
                                  icon: const Icon(
                                    Icons.rate_review_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'En revisión',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: completado
                                        ? const Color(0xFF10B981)
                                        : p.accent,
                                    foregroundColor: completado
                                        ? Colors.white
                                        : (p.isDark
                                            ? Colors.black
                                            : Colors.white),
                                    disabledBackgroundColor: completado
                                        ? const Color(0xFF10B981)
                                        : null,
                                    disabledForegroundColor:
                                        completado ? Colors.white : null,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _marcando || completado
                                      ? null
                                      : () => _marcar('completado', 100),
                                  icon: _marcando
                                      ? SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: p.isDark
                                                ? Colors.black
                                                : Colors.white,
                                          ),
                                        )
                                      : Icon(
                                          completado
                                              ? Icons.check_rounded
                                              : Icons.check_circle_outline,
                                          size: 16,
                                        ),
                                  label: Text(
                                    completado
                                        ? 'Completado'
                                        : 'Completar',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
