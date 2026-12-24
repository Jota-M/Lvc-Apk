// screens/dashboard/docente/temario/temario_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/temario_docente.dart';
import '../../../../providers/temario_docente_provider.dart';
import '../../../../services/temario_docente_service.dart';
import 'docente_tema_contenido_screen.dart';

class TemarioDetalleScreen extends ConsumerWidget {
  const TemarioDetalleScreen({
    super.key,
    required this.gradoMateriaId,
    required this.materiaNombre,
    required this.gradoNombre,
    required this.paraleloNombre,
  });

  final int gradoMateriaId;
  final String materiaNombre;
  final String gradoNombre;
  final String paraleloNombre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unidadesAsync = ref.watch(temarioDocenteProvider(gradoMateriaId));
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(materiaNombre, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: unidadesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Error: $e'))),
        data: (unidades) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(temarioDocenteProvider(gradoMateriaId)),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Banner institucional cabecera
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: _HeaderBannerCurso(
                    materiaNombre: materiaNombre,
                    gradoNombre: gradoNombre,
                    paraleloNombre: paraleloNombre,
                    totalUnidades: unidades.length,
                    totalTemas: unidades.fold<int>(0, (sum, u) => sum + u.temas.length),
                  ),
                ),
              ),

              if (unidades.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.auto_stories_outlined,
                            size: 34,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Sin unidades aún',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Crea tu primera unidad temática y agrégale temas con contenidos interactivos, quizzes y recursos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _UnidadCard(
                          unidad: unidades[i],
                          gradoMateriaId: gradoMateriaId,
                          materiaNombre: materiaNombre,
                        ),
                      ),
                      childCount: unidades.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => _FormUnidadSheet(gradoMateriaId: gradoMateriaId),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Nueva unidad'),
      ),
    );
  }
}

// ── BANNER INSTITUCIONAL CURSO ─────────────────────────────────────────────
class _HeaderBannerCurso extends StatelessWidget {
  const _HeaderBannerCurso({
    required this.materiaNombre,
    required this.gradoNombre,
    required this.paraleloNombre,
    required this.totalUnidades,
    required this.totalTemas,
  });

  final String materiaNombre;
  final String gradoNombre;
  final String paraleloNombre;
  final int totalUnidades;
  final int totalTemas;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [theme.colorScheme.primary, theme.colorScheme.secondary],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : theme.colorScheme.primary).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '$gradoNombre "$paraleloNombre"',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$totalUnidades unid. • $totalTemas temas',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            materiaNombre,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Planificación curricular, temas interactivos y material de clase.',
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnidadCard extends ConsumerStatefulWidget {
  const _UnidadCard({
    required this.unidad,
    required this.gradoMateriaId,
    required this.materiaNombre,
  });
  final UnidadTemario unidad;
  final int gradoMateriaId;
  final String materiaNombre;

  @override
  ConsumerState<_UnidadCard> createState() => _UnidadCardState();
}

class _UnidadCardState extends ConsumerState<_UnidadCard> {
  bool _expandido = true;

  Future<void> _eliminarUnidad() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar unidad'),
        content: Text('¿Eliminar "${widget.unidad.titulo}" y todos sus temas? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await TemarioDocenteService.eliminarUnidad(widget.unidad.unidadId);
        ref.invalidate(temarioDocenteProvider(widget.gradoMateriaId));
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo eliminar: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final u = widget.unidad;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _expandido = !_expandido),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text('${u.numero}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: theme.colorScheme.primary)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        Text('${u.temas.length} temas', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                    onPressed: _eliminarUnidad,
                  ),
                  Icon(_expandido ? Icons.expand_less : Icons.expand_more, color: Colors.grey),
                ],
              ),
            ),
          ),
          if (_expandido) ...[
            const Divider(height: 1),
            ...u.temas.map(
              (t) => _TemaTile(
                tema: t,
                gradoMateriaId: widget.gradoMateriaId,
                materiaNombre: widget.materiaNombre,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => _FormTemaSheet(
                      unidadTematicaId: u.unidadId,
                      gradoMateriaId: widget.gradoMateriaId,
                      siguienteNumero: u.temas.isEmpty ? 1 : (u.temas.map((t) => t.temaNumero).reduce((a, b) => a > b ? a : b) + 1),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Agregar tema'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TemaTile extends ConsumerWidget {
  const _TemaTile({
    required this.tema,
    required this.gradoMateriaId,
    required this.materiaNombre,
  });
  final TemarioFila tema;
  final int gradoMateriaId;
  final String materiaNombre;

  Future<void> _eliminar(BuildContext context, WidgetRef ref) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar tema'),
        content: Text('¿Eliminar "${tema.temaTitulo}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await TemarioDocenteService.eliminarTema(tema.temaId);
        ref.invalidate(temarioDocenteProvider(gradoMateriaId));
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo eliminar: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 14, right: 8),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DocenteTemaContenidoScreen(
              temaId: tema.temaId,
              temaTitulo: tema.temaTitulo,
              numeroTema: tema.temaNumero,
              materiaNombre: materiaNombre,
              gradoMateriaId: gradoMateriaId,
            ),
          ),
        );
      },
      leading: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: const Color(0xFF7C3AED).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.auto_awesome_rounded, size: 16, color: Color(0xFF7C3AED)),
      ),
      title: Text(
        '${tema.temaNumero}. ${tema.temaTitulo}',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        [
          if (tema.nivelDificultad != null) tema.nivelDificultad!.label,
          '${tema.totalMateriales} material${tema.totalMateriales == 1 ? '' : 'es'}',
          'Toca para ver / crear contenido con IA ✨',
        ].join(' · '),
        style: TextStyle(fontSize: 10.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
            onPressed: () => _eliminar(context, ref),
          ),
          const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════ FORMULARIOS ══════════════════════════

class _FormUnidadSheet extends ConsumerStatefulWidget {
  const _FormUnidadSheet({required this.gradoMateriaId});
  final int gradoMateriaId;

  @override
  ConsumerState<_FormUnidadSheet> createState() => _FormUnidadSheetState();
}

class _FormUnidadSheetState extends ConsumerState<_FormUnidadSheet> {
  final _numeroCtrl = TextEditingController();
  final _tituloCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  bool _guardando = false;

  Future<void> _guardar() async {
    if (_tituloCtrl.text.trim().isEmpty || _numeroCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Completá número y título')));
      return;
    }
    setState(() => _guardando = true);
    try {
      await TemarioDocenteService.crearUnidad(
        gradoMateriaId: widget.gradoMateriaId,
        numeroUnidad: int.tryParse(_numeroCtrl.text) ?? 1,
        titulo: _tituloCtrl.text.trim(),
        descripcion: _descripcionCtrl.text.trim().isEmpty ? null : _descripcionCtrl.text.trim(),
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unidad creada. Agregale un tema para que aparezca en la lista.')),
        );
        ref.invalidate(temarioDocenteProvider(widget.gradoMateriaId));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo crear: $e')));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Nueva unidad', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 16),
            TextField(
              controller: _numeroCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Número de unidad'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tituloCtrl,
              decoration: const InputDecoration(labelText: 'Título', hintText: 'Ej. Números racionales'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descripcionCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _guardando ? null : _guardar,
                child: _guardando
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Crear unidad'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormTemaSheet extends ConsumerStatefulWidget {
  const _FormTemaSheet({required this.unidadTematicaId, required this.gradoMateriaId, required this.siguienteNumero});
  final int unidadTematicaId;
  final int gradoMateriaId;
  final int siguienteNumero;

  @override
  ConsumerState<_FormTemaSheet> createState() => _FormTemaSheetState();
}

class _FormTemaSheetState extends ConsumerState<_FormTemaSheet> {
  late final _numeroCtrl = TextEditingController(text: widget.siguienteNumero.toString());
  final _tituloCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  NivelDificultad? _nivel;
  bool _guardando = false;

  Future<void> _guardar() async {
    if (_tituloCtrl.text.trim().isEmpty || _numeroCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Completá número y título')));
      return;
    }
    setState(() => _guardando = true);
    try {
      await TemarioDocenteService.crearTema(
        unidadTematicaId: widget.unidadTematicaId,
        numeroTema: int.tryParse(_numeroCtrl.text) ?? widget.siguienteNumero,
        titulo: _tituloCtrl.text.trim(),
        descripcion: _descripcionCtrl.text.trim().isEmpty ? null : _descripcionCtrl.text.trim(),
        nivelDificultad: _nivel,
      );
      if (mounted) {
        Navigator.pop(context);
        ref.invalidate(temarioDocenteProvider(widget.gradoMateriaId));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo crear: $e')));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Nuevo tema', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 16),
            TextField(
              controller: _numeroCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Número de tema'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tituloCtrl,
              decoration: const InputDecoration(labelText: 'Título', hintText: 'Ej. Suma y resta de fracciones'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descripcionCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: NivelDificultad.values.map((n) {
                final selected = _nivel == n;
                return ChoiceChip(
                  label: Text(n.label, style: const TextStyle(fontSize: 11.5)),
                  selected: selected,
                  onSelected: (_) => setState(() => _nivel = selected ? null : n),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _guardando ? null : _guardar,
                child: _guardando
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Crear tema'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}