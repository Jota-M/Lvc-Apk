// lib/screens/dashboard/docente/materiales/docente_material_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../models/materiales_docente.dart';
import '../../../../providers/materiales_docente_provider.dart';
import '../../../../services/materiales_docente_service.dart';
import '../../estudiante/abrir_material_util.dart';
import '../widgets/docente_module_ui.dart';

class DocenteMaterialDetalleScreen extends ConsumerStatefulWidget {
  const DocenteMaterialDetalleScreen({
    super.key,
    required this.materialInicial,
    required this.materia,
  });

  final MaterialDocenteItem materialInicial;
  final MateriaDocenteNotas materia;

  @override
  ConsumerState<DocenteMaterialDetalleScreen> createState() => _DocenteMaterialDetalleScreenState();
}

class _DocenteMaterialDetalleScreenState extends ConsumerState<DocenteMaterialDetalleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _comentarioCtrl = TextEditingController();
  int? _comentarioPadreId;
  String? _comentarioPadreAutor;
  bool _enviandoComentario = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _comentarioCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviarComentario(int materialId) async {
    final texto = _comentarioCtrl.text.trim();
    if (texto.isEmpty) return;

    setState(() => _enviandoComentario = true);
    try {
      await MaterialesDocenteService.crearComentario(
        materialId,
        contenido: texto,
        comentarioPadreId: _comentarioPadreId,
      );
      _comentarioCtrl.clear();
      setState(() {
        _comentarioPadreId = null;
        _comentarioPadreAutor = null;
      });
      ref.invalidate(comentariosMaterialProvider(materialId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Respuesta enviada'), behavior: SnackBarBehavior.floating),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al enviar: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _enviandoComentario = false);
    }
  }

  Future<void> _marcarDudaResuelta(int materialId, int comentarioId) async {
    try {
      await MaterialesDocenteService.resolverDuda(materialId, comentarioId);
      ref.invalidate(comentariosMaterialProvider(materialId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Duda marcada como resuelta ✅'), behavior: SnackBarBehavior.floating),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al resolver duda: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    const materialOrange = Color(0xFFF97316);

    final materialAsync = ref.watch(materialDetalleProvider(widget.materialInicial.id));
    final material = materialAsync.value ?? widget.materialInicial;

    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: material.titulo,
                subtitulo: material.tipoMaterialNombre ??
                    (material.esEnlaceExterno ? 'Enlace Web' : 'Documento'),
                trailingIcon: material.esEnlaceExterno
                    ? Icons.link_rounded
                    : Icons.description_outlined,
              ),
              DocenteSegmentedTabBar(
                controller: _tabController,
                tabs: [
                  docenteSegmentedTab(
                    icon: Icons.description_outlined,
                    label: 'Recurso',
                  ),
                  docenteSegmentedTab(
                    icon: Icons.question_answer_outlined,
                    label: 'Dudas',
                  ),
                  docenteSegmentedTab(
                    icon: Icons.bar_chart_rounded,
                    label: 'Estadísticas',
                  ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
          // ── PESTAÑA 1: ARCHIVO Y FICHA TÉCNICA ─────────────────────────
          ListView(
            padding: const EdgeInsets.all(18),
            children: [
              // Tarjeta principal del recurso
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: materialOrange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            material.esEnlaceExterno ? Icons.link_rounded : Icons.insert_drive_file_rounded,
                            color: materialOrange,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                material.titulo,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                material.tipoMaterialNombre ?? (material.esEnlaceExterno ? 'Enlace Web' : 'Documento'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (material.descripcion != null && material.descripcion!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        material.descripcion!,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.35,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: materialOrange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          final url = material.urlAbrir;
                          if (url == null || url.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('No hay archivo o enlace asociado.')),
                            );
                            return;
                          }
                          abrirMaterial(
                            context,
                            url: url,
                            titulo: material.titulo,
                            tipoNombre: material.tipoMaterialNombre,
                            tipoMime: material.tipoMime,
                          );
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: Text(
                          material.esEnlaceExterno ? 'Abrir Enlace Web' : 'Visualizar / Abrir Documento',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Ficha técnica del material
              Text(
                'INFORMACIÓN DEL RECURSO',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.qr_code_rounded,
                      label: 'Código',
                      value: material.codigoMaterial ?? 'MAT-${material.id}',
                    ),
                    Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.15)),
                    _InfoRow(
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Estado',
                      value: material.estaPublicado ? 'Publicado' : 'Borrador / Oculto',
                      valueColor: material.estaPublicado ? Colors.green : Colors.amber.shade800,
                    ),
                    if (material.nombreArchivo != null) ...[
                      Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.15)),
                      _InfoRow(
                        icon: Icons.attachment_rounded,
                        label: 'Archivo',
                        value: material.nombreArchivo!,
                      ),
                    ],
                    if (material.tamanoLegible.isNotEmpty) ...[
                      Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.15)),
                      _InfoRow(
                        icon: Icons.data_usage_rounded,
                        label: 'Tamaño',
                        value: material.tamanoLegible,
                      ),
                    ],
                    Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.15)),
                    _InfoRow(
                      icon: Icons.star_border_rounded,
                      label: 'Destacado',
                      value: material.esDestacado ? 'Sí (Fijado)' : 'No',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Temas vinculados
              if (material.temas.isNotEmpty) ...[
                Text(
                  'TEMAS ASOCIADOS',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: material.temas.map((t) {
                    return Chip(
                      label: Text(t.temaTitulo ?? 'Tema ${t.temaId}'),
                      backgroundColor: primary.withValues(alpha: 0.1),
                      side: BorderSide(color: primary.withValues(alpha: 0.3)),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),

          // ── PESTAÑA 2: DUDAS Y COMENTARIOS ACADÉMICOS ───────────────────
          _ComentariosDudasTab(
            materialId: material.id,
            comentarioCtrl: _comentarioCtrl,
            comentarioPadreId: _comentarioPadreId,
            comentarioPadreAutor: _comentarioPadreAutor,
            enviando: _enviandoComentario,
            onResponder: (padreId, autor) {
              setState(() {
                _comentarioPadreId = padreId;
                _comentarioPadreAutor = autor;
              });
            },
            onCancelarRespuesta: () {
              setState(() {
                _comentarioPadreId = null;
                _comentarioPadreAutor = null;
              });
            },
            onEnviar: () => _enviarComentario(material.id),
            onMarcarResuelta: (id) => _marcarDudaResuelta(material.id, id),
          ),

          // ── PESTAÑA 3: ESTADÍSTICAS DE INTERACCIÓN ──────────────────────
          _EstadisticasTab(materialId: material.id),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// COMPONENTE: HILO DE COMENTARIOS Y DUDAS
// ─────────────────────────────────────────────────────────────
class _ComentariosDudasTab extends ConsumerWidget {
  const _ComentariosDudasTab({
    required this.materialId,
    required this.comentarioCtrl,
    required this.comentarioPadreId,
    required this.comentarioPadreAutor,
    required this.enviando,
    required this.onResponder,
    required this.onCancelarRespuesta,
    required this.onEnviar,
    required this.onMarcarResuelta,
  });

  final int materialId;
  final TextEditingController comentarioCtrl;
  final int? comentarioPadreId;
  final String? comentarioPadreAutor;
  final bool enviando;
  final void Function(int padreId, String autor) onResponder;
  final VoidCallback onCancelarRespuesta;
  final VoidCallback onEnviar;
  final void Function(int comentarioId) onMarcarResuelta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final comentariosAsync = ref.watch(comentariosMaterialProvider(materialId));

    return Column(
      children: [
        // Lista de comentarios
        Expanded(
          child: comentariosAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error al cargar comentarios: $e')),
            data: (comentarios) {
              if (comentarios.isEmpty) {
                return ListView(
                  padding: const EdgeInsets.all(32),
                  children: const [
                    SizedBox(height: 40),
                    Icon(Icons.forum_outlined, size: 48, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      'No hay dudas o comentarios aún',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Cuando tus alumnos tengan preguntas sobre este recurso aparecerán aquí.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: comentarios.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final c = comentarios[i];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.esDuda && !c.resuelto
                          ? const Color(0xFF8B5CF6).withValues(alpha: 0.06)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: c.esDuda && !c.resuelto
                            ? const Color(0xFF8B5CF6).withValues(alpha: 0.3)
                            : theme.dividerColor.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: primary.withValues(alpha: 0.2),
                              child: Text(
                                (c.usuarioNombre != null && c.usuarioNombre!.isNotEmpty)
                                    ? c.usuarioNombre![0].toUpperCase()
                                    : 'E',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: primary),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                c.usuarioNombre ?? 'Estudiante',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                            if (c.esDuda)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (c.resuelto ? Colors.green : const Color(0xFF8B5CF6)).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  c.resuelto ? 'Resuelta ✅' : 'Duda Pendiente ❓',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: c.resuelto ? Colors.green : const Color(0xFF8B5CF6),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(c.contenido, style: const TextStyle(fontSize: 13.5)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (c.esDuda && !c.resuelto) ...[
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.green,
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                ),
                                onPressed: () => onMarcarResuelta(c.id),
                                icon: const Icon(Icons.check_circle_outline, size: 14),
                                label: const Text('Marcar resuelta', style: TextStyle(fontSize: 11.5)),
                              ),
                              const SizedBox(width: 8),
                            ],
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: primary,
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              ),
                              onPressed: () => onResponder(c.id, c.usuarioNombre ?? 'Estudiante'),
                              icon: const Icon(Icons.reply_rounded, size: 14),
                              label: const Text('Responder', style: TextStyle(fontSize: 11.5)),
                            ),
                          ],
                        ),
                        // Respuestas anidadas
                        if (c.respuestas.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(left: 16),
                            child: Column(
                              children: c.respuestas.map((r) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: primary.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            r.usuarioNombre ?? 'Docente',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: primary,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: primary,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text('DOCENTE', style: TextStyle(fontSize: 8.5, color: Colors.white, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(r.contenido, style: const TextStyle(fontSize: 12.5)),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),

        // Barra inferior para responder o comentar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2))),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (comentarioPadreAutor != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Text('Respondiendo a: $comentarioPadreAutor',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: primary)),
                        const Spacer(),
                        InkWell(
                          onTap: onCancelarRespuesta,
                          child: const Icon(Icons.close_rounded, size: 16),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: comentarioCtrl,
                        decoration: InputDecoration(
                          hintText: comentarioPadreAutor != null
                              ? 'Escribe tu respuesta aclaratoria...'
                              : 'Escribe un comentario o aclaración...',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: enviando ? null : onEnviar,
                      icon: enviando
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_rounded, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// COMPONENTE: ESTADÍSTICAS
// ─────────────────────────────────────────────────────────────
class _EstadisticasTab extends ConsumerWidget {
  const _EstadisticasTab({required this.materialId});

  final int materialId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(estadisticasMaterialProvider(materialId));

    return statsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar estadísticas: $e')),
      data: (stats) {
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.visibility_rounded,
                    label: 'Vistas Totales',
                    value: '${stats.totalVistas}',
                    color: const Color(0xFF3B82F6),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.cloud_download_rounded,
                    label: 'Descargas',
                    value: '${stats.totalDescargas}',
                    color: const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.people_alt_rounded,
                    label: 'Alumnos Accedieron',
                    value: '${stats.estudiantesUnicos}',
                    color: const Color(0xFFF97316),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.timer_rounded,
                    label: 'Tiempo Promedio',
                    value: stats.duracionPromedioSegundos > 0
                        ? '${(stats.duracionPromedioSegundos / 60).toStringAsFixed(1)} min'
                        : 'N/A',
                    color: const Color(0xFF8B5CF6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Las estadísticas se actualizan automáticamente cuando los estudiantes abren o descargan el material en la app o web.',
                      style: TextStyle(fontSize: 12, color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
          ),
        ],
      ),
    );
  }
}
