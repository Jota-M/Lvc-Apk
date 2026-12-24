// lib/screens/dashboard/docente/materiales/docente_materia_materiales_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../models/materiales_docente.dart';
import '../../../../providers/materiales_docente_provider.dart';
import '../../../../services/materiales_docente_service.dart';
import 'subir_material_screen.dart';
import 'docente_material_detalle_screen.dart';
import '../../estudiante/abrir_material_util.dart';
import '../temario/temario_detalle_screen.dart';

enum _FiltroEstado { todos, publicados, borradores }

class DocenteMateriaMaterialesScreen extends ConsumerStatefulWidget {
  const DocenteMateriaMaterialesScreen({
    super.key,
    required this.materia,
    required this.trimestres,
  });

  final MateriaDocenteNotas materia;
  final List<MateriaDocenteNotas> trimestres;

  @override
  ConsumerState<DocenteMateriaMaterialesScreen> createState() => _DocenteMateriaMaterialesScreenState();
}

class _DocenteMateriaMaterialesScreenState extends ConsumerState<DocenteMateriaMaterialesScreen> {
  late MateriaDocenteNotas _materiaActiva;
  String _busqueda = '';
  int? _filtroTipoId;
  _FiltroEstado _filtroEstado = _FiltroEstado.todos;
  bool _vistaCuadricula = false;

  @override
  void initState() {
    super.initState();
    _materiaActiva = widget.materia;
  }

  MaterialesDocenteFiltros get _filtrosActuales {
    bool? soloPub;
    if (_filtroEstado == _FiltroEstado.publicados) soloPub = true;
    if (_filtroEstado == _FiltroEstado.borradores) soloPub = false;

    return MaterialesDocenteFiltros(
      asignacionDocenteId: _materiaActiva.asignacionId,
      tipoMaterialId: _filtroTipoId,
      soloPublicados: soloPub,
      limit: 60,
    );
  }

  void _refrescar() {
    ref.invalidate(materialesDocenteProvider(_filtrosActuales));
  }

  Future<void> _cambiarPublicacion(MaterialDocenteItem item) async {
    try {
      if (item.estaPublicado) {
        await MaterialesDocenteService.actualizarMaterial(
          item.id,
          visibleParaEstudiantes: false,
        );
      } else {
        await MaterialesDocenteService.publicarMaterial(item.id);
      }
      _refrescar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(item.estaPublicado ? 'Material ocultado a los estudiantes' : 'Material publicado correctamente'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cambiar publicación: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _confirmarEliminar(MaterialDocenteItem item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('¿Eliminar material?'),
        content: Text('Se eliminará "${item.titulo}". Los estudiantes ya no podrán acceder a él.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      try {
        await MaterialesDocenteService.eliminarMaterial(item.id);
        _refrescar();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Material eliminado correctamente'), behavior: SnackBarBehavior.floating),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al eliminar: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _obtenerColorTipo(MaterialDocenteItem item) {
    if (item.tipoMaterialColor != null && item.tipoMaterialColor!.isNotEmpty) {
      try {
        final clean = item.tipoMaterialColor!.replaceAll('#', '');
        return Color(int.parse('FF$clean', radix: 16));
      } catch (_) {}
    }
    final nombre = (item.tipoMaterialNombre ?? '').toLowerCase();
    if (nombre.contains('pdf')) return const Color(0xFFEF4444);
    if (nombre.contains('video') || nombre.contains('youtube')) return const Color(0xFF8B5CF6);
    if (nombre.contains('enlace') || item.esEnlaceExterno) return const Color(0xFF10B981);
    if (nombre.contains('presentaci') || nombre.contains('powerpoint')) return const Color(0xFFF97316);
    return const Color(0xFF3B82F6);
  }

  IconData _obtenerIconoTipo(MaterialDocenteItem item) {
    final nombre = (item.tipoMaterialNombre ?? '').toLowerCase();
    if (nombre.contains('pdf')) return Icons.picture_as_pdf_rounded;
    if (nombre.contains('video') || nombre.contains('youtube')) return Icons.play_circle_fill_rounded;
    if (nombre.contains('enlace') || item.esEnlaceExterno) return Icons.link_rounded;
    if (nombre.contains('presentaci') || nombre.contains('powerpoint')) return Icons.slideshow_rounded;
    if (nombre.contains('imagen') || nombre.contains('foto')) return Icons.image_rounded;
    return Icons.article_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    const materialOrange = Color(0xFFF97316);

    final materialesAsync = ref.watch(materialesDocenteProvider(_filtrosActuales));
    final tiposAsync = ref.watch(tiposMaterialProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _materiaActiva.materiaNombre,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              '${_materiaActiva.gradoNombre} "${_materiaActiva.paraleloNombre}" · Materiales',
              style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_stories_rounded, color: Color(0xFF7C3AED)),
            tooltip: 'Ver Temario y Curso IA',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TemarioDetalleScreen(
                    gradoMateriaId: _materiaActiva.gradoMateriaId,
                    materiaNombre: _materiaActiva.materiaNombre,
                    gradoNombre: _materiaActiva.gradoNombre,
                    paraleloNombre: _materiaActiva.paraleloNombre,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(_vistaCuadricula ? Icons.view_list_rounded : Icons.grid_view_rounded),
            tooltip: _vistaCuadricula ? 'Vista de lista' : 'Vista de cuadrícula',
            onPressed: () => setState(() => _vistaCuadricula = !_vistaCuadricula),
          ),
          const SizedBox(width: 4),
        ],
        bottom: widget.trimestres.length > 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(46),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: widget.trimestres.map((trim) {
                        final activo = trim.periodoEvaluacionId == _materiaActiva.periodoEvaluacionId;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(trim.trimestreNombre ?? trim.periodoNombre),
                            selected: activo,
                            selectedColor: primary,
                            labelStyle: TextStyle(
                              color: activo ? (isDark ? Colors.black : Colors.white) : theme.colorScheme.onSurface,
                              fontWeight: activo ? FontWeight.bold : FontWeight.normal,
                              fontSize: 12,
                            ),
                            onSelected: (_) => setState(() => _materiaActiva = trim),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              )
            : null,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: materialOrange,
        foregroundColor: Colors.white,
        onPressed: () async {
          final creado = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => SubirMaterialScreen(materia: _materiaActiva),
            ),
          );
          if (creado == true) _refrescar();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Subir Material', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refrescar(),
        child: Column(
          children: [
            // ── Zona de Búsqueda y Filtros ──────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border: Border(bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15))),
              ),
              child: Column(
                children: [
                  // Input de búsqueda
                  TextField(
                    onChanged: (v) => setState(() => _busqueda = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Buscar material por título...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: primary, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Fila 1: Filtro por Tipo de Material (Dinámico)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChipCustom(
                          label: 'Todos los tipos',
                          selected: _filtroTipoId == null,
                          color: primary,
                          onTap: () => setState(() => _filtroTipoId = null),
                        ),
                        const SizedBox(width: 8),
                        ...tiposAsync.when(
                          loading: () => [const SizedBox.shrink()],
                          error: (_, _) => [const SizedBox.shrink()],
                          data: (tipos) => tipos.map((t) {
                            final sel = _filtroTipoId == t.id;
                            Color chipCol = primary;
                            if (t.color != null && t.color!.isNotEmpty) {
                              try {
                                final cl = t.color!.replaceAll('#', '');
                                chipCol = Color(int.parse('FF$cl', radix: 16));
                              } catch (_) {}
                            }
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _FilterChipCustom(
                                label: t.nombre,
                                selected: sel,
                                color: chipCol,
                                onTap: () => setState(() => _filtroTipoId = sel ? null : t.id),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Fila 2: Filtro por Estado (Todos, Publicados, Borradores)
                  Row(
                    children: [
                      _EstadoFilterChip(
                        label: 'Todos',
                        selected: _filtroEstado == _FiltroEstado.todos,
                        onTap: () => setState(() => _filtroEstado = _FiltroEstado.todos),
                      ),
                      const SizedBox(width: 8),
                      _EstadoFilterChip(
                        label: 'Publicados',
                        selected: _filtroEstado == _FiltroEstado.publicados,
                        color: Colors.green,
                        onTap: () => setState(() => _filtroEstado = _FiltroEstado.publicados),
                      ),
                      const SizedBox(width: 8),
                      _EstadoFilterChip(
                        label: 'Borradores / Ocultos',
                        selected: _filtroEstado == _FiltroEstado.borradores,
                        color: Colors.amber.shade800,
                        onTap: () => setState(() => _filtroEstado = _FiltroEstado.borradores),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Contenido de Materiales ─────────────────────────────────────
            Expanded(
              child: materialesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Center(child: Text('Error al cargar materiales: $e', style: const TextStyle(color: Colors.red))),
                  ],
                ),
                data: (response) {
                  final items = response.materiales.where((m) {
                    if (_busqueda.isEmpty) return true;
                    return m.titulo.toLowerCase().contains(_busqueda) ||
                        (m.descripcion ?? '').toLowerCase().contains(_busqueda);
                  }).toList();

                  if (items.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(32),
                      children: [
                        const SizedBox(height: 40),
                        Center(
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: materialOrange.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.folder_open_rounded, size: 40, color: materialOrange),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          response.materiales.isEmpty
                              ? 'Aún no has subido materiales en este curso'
                              : 'No hay materiales con el filtro actual',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          response.materiales.isEmpty
                              ? 'Presiona "Subir Material" para compartir documentos, guías o enlaces con tus alumnos.'
                              : 'Prueba cambiando los filtros de tipo o estado.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                        if (response.materiales.isEmpty) ...[
                          const SizedBox(height: 24),
                          Center(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: materialOrange,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () async {
                                final creado = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => SubirMaterialScreen(materia: _materiaActiva),
                                  ),
                                );
                                if (creado == true) _refrescar();
                              },
                              icon: const Icon(Icons.cloud_upload_rounded),
                              label: const Text('Subir Primer Material'),
                            ),
                          ),
                        ],
                      ],
                    );
                  }

                  if (_vistaCuadricula) {
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.82,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final mat = items[i];
                        return _MaterialDocenteGridCard(
                          material: mat,
                          colorTipo: _obtenerColorTipo(mat),
                          iconoTipo: _obtenerIconoTipo(mat),
                          onTap: () => _navegarDetalle(mat),
                          onCambiarPublicacion: () => _cambiarPublicacion(mat),
                          onEliminar: () => _confirmarEliminar(mat),
                        );
                      },
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final mat = items[i];
                      return _MaterialDocenteListTile(
                        material: mat,
                        colorTipo: _obtenerColorTipo(mat),
                        iconoTipo: _obtenerIconoTipo(mat),
                        onTap: () => _navegarDetalle(mat),
                        onAbrir: () => _abrirMaterialDirecto(mat),
                        onCambiarPublicacion: () => _cambiarPublicacion(mat),
                        onEliminar: () => _confirmarEliminar(mat),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navegarDetalle(MaterialDocenteItem mat) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DocenteMaterialDetalleScreen(
          materialInicial: mat,
          materia: _materiaActiva,
        ),
      ),
    );
    _refrescar();
  }

  Future<void> _abrirMaterialDirecto(MaterialDocenteItem mat) async {
    final url = mat.urlAbrir;
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este material no tiene archivo o enlace asignado.')),
      );
      return;
    }
    await abrirMaterial(
      context,
      url: url,
      titulo: mat.titulo,
      tipoNombre: mat.tipoMaterialNombre,
      tipoMime: mat.tipoMime,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// WIDGETS AUXILIARES: CHIPS Y TARJETAS
// ─────────────────────────────────────────────────────────────

class _FilterChipCustom extends StatelessWidget {
  const _FilterChipCustom({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: isDark ? 0.25 : 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : theme.dividerColor.withValues(alpha: 0.25),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? color : theme.colorScheme.onSurface.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}

class _EstadoFilterChip extends StatelessWidget {
  const _EstadoFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chipColor = color ?? theme.colorScheme.primary;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? chipColor.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? chipColor : theme.dividerColor.withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            color: selected ? chipColor : theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}

class _MaterialDocenteListTile extends StatelessWidget {
  const _MaterialDocenteListTile({
    required this.material,
    required this.colorTipo,
    required this.iconoTipo,
    required this.onTap,
    required this.onAbrir,
    required this.onCambiarPublicacion,
    required this.onEliminar,
  });

  final MaterialDocenteItem material;
  final Color colorTipo;
  final IconData iconoTipo;
  final VoidCallback onTap;
  final VoidCallback onAbrir;
  final VoidCallback onCambiarPublicacion;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ícono del tipo
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorTipo.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(iconoTipo, color: colorTipo, size: 24),
            ),
            const SizedBox(width: 12),

            // Contenido
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (material.esDestacado) ...[
                        const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                        const SizedBox(width: 3),
                      ],
                      Expanded(
                        child: Text(
                          material.titulo,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  if (material.descripcion != null && material.descripcion!.isNotEmpty)
                    Text(
                      material.descripcion!,
                      style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Badge publicado o borrador
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: (material.estaPublicado ? Colors.green : Colors.amber.shade800).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          material.estaPublicado ? 'Publicado' : 'Borrador',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: material.estaPublicado ? Colors.green : Colors.amber.shade800,
                          ),
                        ),
                      ),
                      // Peso o Enlace
                      if (material.tamanoLegible.isNotEmpty)
                        Text(
                          material.tamanoLegible,
                          style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                        )
                      else if (material.esEnlaceExterno)
                        const Text(
                          'Enlace Web',
                          style: TextStyle(fontSize: 10.5, color: Colors.grey),
                        ),
                      // Vistas / Comentarios
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.visibility_outlined, size: 12, color: Colors.grey),
                          const SizedBox(width: 2),
                          Text('${material.totalVistas}', style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                        ],
                      ),
                      if (material.totalComentarios > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.chat_bubble_outline_rounded, size: 12, color: Color(0xFF8B5CF6)),
                            const SizedBox(width: 2),
                            Text('${material.totalComentarios}',
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF8B5CF6))),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Menú popup de acciones
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 18, color: Colors.grey),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (val) {
                if (val == 'abrir') onAbrir();
                if (val == 'detalle') onTap();
                if (val == 'publicar') onCambiarPublicacion();
                if (val == 'eliminar') onEliminar();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'abrir',
                  child: Row(
                    children: [
                      Icon(Icons.open_in_new_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('Abrir recurso', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'detalle',
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('Ver detalle y dudas', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'publicar',
                  child: Row(
                    children: [
                      Icon(
                        material.estaPublicado ? Icons.visibility_off_outlined : Icons.publish_rounded,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(material.estaPublicado ? 'Ocultar a alumnos' : 'Publicar ahora', style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'eliminar',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 16, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Eliminar', style: TextStyle(fontSize: 13, color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MaterialDocenteGridCard extends StatelessWidget {
  const _MaterialDocenteGridCard({
    required this.material,
    required this.colorTipo,
    required this.iconoTipo,
    required this.onTap,
    required this.onCambiarPublicacion,
    required this.onEliminar,
  });

  final MaterialDocenteItem material;
  final Color colorTipo;
  final IconData iconoTipo;
  final VoidCallback onTap;
  final VoidCallback onCambiarPublicacion;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorTipo.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(iconoTipo, color: colorTipo, size: 20),
                ),
                if (material.esDestacado)
                  const Icon(Icons.star_rounded, size: 18, color: Colors.amber)
                else
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: material.estaPublicado ? Colors.green : Colors.grey,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              material.titulo,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  material.tamanoLegible.isNotEmpty
                      ? material.tamanoLegible
                      : (material.esEnlaceExterno ? 'Enlace' : 'Archivo'),
                  style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                ),
                Row(
                  children: [
                    const Icon(Icons.visibility_outlined, size: 11, color: Colors.grey),
                    const SizedBox(width: 2),
                    Text('${material.totalVistas}', style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
