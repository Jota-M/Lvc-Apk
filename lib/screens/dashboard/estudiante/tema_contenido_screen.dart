import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/tema_contenido.dart';
import '../../../providers/materiales_provider.dart';
import '../../../services/estudiante_service.dart';
import 'materiales_por_tema_screen.dart';
import 'quiz_section.dart';

const Map<String, Map<String, dynamic>> _estadosProgreso = {
  'no_iniciado': {'label': 'No iniciado', 'icon': Icons.radio_button_unchecked, 'color': Color(0xFF9CA3AF)},
  'en_progreso': {'label': 'En progreso', 'icon': Icons.autorenew, 'color': Color(0xFF2563EB)},
  'revisando': {'label': 'Revisando', 'icon': Icons.autorenew, 'color': Color(0xFFD97706)},
  'completado': {'label': 'Completado', 'icon': Icons.check_circle, 'color': Color(0xFF16A34A)},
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
  ConsumerState<TemaContenidoScreen> createState() => _TemaContenidoScreenState();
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
      EstudianteService.actualizarProgreso(widget.temaId, estado: 'en_progreso', porcentajeAvance: 10)
          .catchError((_) {});
      if (mounted) setState(() => _estado = 'en_progreso');
      _invalidarTemario();
    }
  }

  Future<void> _marcar(String nuevoEstado, double porcentaje) async {
    setState(() => _marcando = true);
    try {
      await EstudianteService.actualizarProgreso(widget.temaId, estado: nuevoEstado, porcentajeAvance: porcentaje);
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
    final info = _estadosProgreso[_estado] ?? _estadosProgreso['no_iniciado']!;
    final completado = _estado == 'completado';

    return Scaffold(
      appBar: AppBar(title: Text(widget.temaTituloFallback)),
      body: FutureBuilder<TemaContenido>(
        future: _futureContenido,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final esPermiso = snapshot.error.toString().contains('403');
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(esPermiso ? Icons.lock_outline : Icons.error_outline, size: 44, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      esPermiso
                          ? 'No tenés permiso para ver el contenido del curso. Pedile al administrador que habilite "tema.leer" para el rol Estudiante.'
                          : 'No se pudo cargar el contenido: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          // El contenido cargó bien: recién ahí consideramos que el
          // estudiante "empezó a leer" y disparamos el auto-marcado.
          WidgetsBinding.instance.addPostFrameCallback((_) => _autoMarcarEnProgreso());

          final tema = snapshot.data!;
          final tieneContenido = tema.contenido != null && tema.contenido!.trim().isNotEmpty;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Unidad ${tema.numeroUnidad} · ${tema.unidadTitulo}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 4),
              Text('${tema.numeroTema}. ${tema.titulo}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 21)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  if (tema.nivelDificultad != null) _Tag(tema.nivelDificultad!, Colors.blue),
                  if (tema.duracionEstimada != null) _Tag('${tema.duracionEstimada} min', Colors.blue),
                  _Tag(info['label'] as String, info['color'] as Color, icon: info['icon'] as IconData),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 12),
              if (tieneContenido)
                MarkdownBody(
                  data: tema.contenido!,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet(
                    p: const TextStyle(fontSize: 15, height: 1.55),
                    h1: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    h2: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                    h3: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                    listBullet: const TextStyle(fontSize: 15),
                    code: TextStyle(
                      fontSize: 13.5,
                      backgroundColor: Colors.grey.shade200,
                      fontFamily: 'monospace',
                    ),
                    blockquotePadding: const EdgeInsets.all(12),
                    blockquoteDecoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('El docente todavía no agregó contenido a este tema.', textAlign: TextAlign.center),
                ),

              // ── Quiz de repaso ──
              QuizSection(temaId: widget.temaId),

              // ── Materiales del tema ──
              if (widget.materialesDisponibles > 0) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MaterialesPorTemaScreen(
                        asignacionDocenteId: widget.asignacionDocenteId,
                        temaId: widget.temaId,
                        temaTitulo: widget.temaTituloFallback,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.folder_open_outlined),
                  label: Text('Ver ${widget.materialesDisponibles} material(es) de este tema'),
                ),
              ],

              // ── Marcar progreso ──
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _marcando || completado ? null : () => _marcar('revisando', 75),
                      icon: const Icon(Icons.rate_review_outlined, size: 16),
                      label: const Text('Marcar en revisión'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _marcando || completado ? null : () => _marcar('completado', 100),
                      icon: _marcando
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Icon(completado ? Icons.check : Icons.check_circle_outline, size: 16),
                      label: Text(completado ? 'Completado' : 'Marcar completado'),
                      style: completado ? FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A)) : null,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, this.color, {this.icon});
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}