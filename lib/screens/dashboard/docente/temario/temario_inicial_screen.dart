// screens/dashboard/docente/temario/temario_inicial_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../models/temario_inicial_docente.dart';
import '../../../../providers/temario_inicial_provider.dart';
import '../../../../services/temario_inicial_service.dart';

class TemarioInicialScreen extends ConsumerStatefulWidget {
  const TemarioInicialScreen({
    super.key,
    required this.gradoMateriaId,
    this.gradoId,
    required this.materiaNombre,
    required this.gradoNombre,
    required this.paraleloNombre,
    this.turnoNombre,
    this.totalEstudiantes,
  });

  final int gradoMateriaId;
  final int? gradoId;
  final String materiaNombre;
  final String gradoNombre;
  final String paraleloNombre;
  final String? turnoNombre;
  final int? totalEstudiantes;

  @override
  ConsumerState<TemarioInicialScreen> createState() => _TemarioInicialScreenState();
}

class _TemarioInicialScreenState extends ConsumerState<TemarioInicialScreen> {
  int _campoSeleccionadoIndex = 0;

  TemarioInicialParams get _params => TemarioInicialParams(
        gradoMateriaId: widget.gradoMateriaId,
        gradoId: widget.gradoId,
      );

  CampoInicial get _campoActual => CampoInicial.campos[_campoSeleccionadoIndex];

  Future<void> _abrirUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo abrir el enlace: $url')),
          );
        }
      }
    }
  }

  void _abrirFormulario({ActividadInicial? actividad}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _FormularioActividadModal(
        gradoMateriaId: widget.gradoMateriaId,
        campoCodigo: _campoActual.codigo,
        campoColor: _campoActual.color,
        actividadAEditar: actividad,
        onGuardadoExitoso: () {
          ref.invalidate(temarioInicialProvider(_params));
        },
      ),
    );
  }

  void _abrirGeneradorIA() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GeneradorActividadesIAModal(
        campoCodigo: _campoActual.codigo,
        campoNombre: _campoActual.nombre,
        gradoNombre: widget.gradoNombre,
        campoColor: _campoActual.color,
        onPropuestaSeleccionada: (propuesta) {
          // Cargar la propuesta en el formulario de creación
          _abrirFormulario(
            actividad: ActividadInicial(
              id: 0,
              gradoMateriaId: widget.gradoMateriaId,
              campoCodigo: _campoActual.codigo,
              tipo: propuesta.tipo,
              titulo: propuesta.titulo,
              descripcion: propuesta.descripcion,
              url: propuesta.sugerenciaYoutubeQuery != null &&
                      propuesta.sugerenciaYoutubeQuery!.isNotEmpty
                  ? 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(propuesta.sugerenciaYoutubeQuery!)}'
                  : null,
              emoji: propuesta.emoji,
              colorFondo: propuesta.colorFondo,
              contenidoInteractivo: propuesta.contenidoInteractivo,
              orden: 0,
              activo: true,
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmarEliminar(ActividadInicial actividad) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_forever_rounded, color: Colors.red),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                '¿Eliminar actividad?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Text(actividad.emoji, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          actividad.titulo,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          actividad.tipo.label,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Esta acción no se puede deshacer y se borrará del temario de los niños.',
              style: TextStyle(fontSize: 13, color: Colors.red),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      try {
        await TemarioInicialService.eliminarActividad(actividad.id);
        ref.invalidate(temarioInicialProvider(_params));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Actividad eliminada')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al eliminar: $e')),
          );
        }
      }
    }
  }

  void _verPreviewInteractivo(ActividadInicial actividad) {
    if (actividad.contenidoInteractivo == null) return;
    showDialog(
      context: context,
      builder: (ctx) => _PreviewInteractivoDialog(
        actividad: actividad,
        contenido: actividad.contenidoInteractivo!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final actividadesAsync = ref.watch(temarioInicialProvider(_params));

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(widget.materiaNombre, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(temarioInicialProvider(_params)),
        child: actividadesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.red, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      'Error al cargar actividades de Inicial',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      err.toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => ref.invalidate(temarioInicialProvider(_params)),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (todasActividades) {
            // Conteo por campo
            final actividadesPorCampo = <String, List<ActividadInicial>>{};
            for (final c in CampoInicial.campos) {
              actividadesPorCampo[c.codigo] = [];
            }
            for (final a in todasActividades) {
              actividadesPorCampo.putIfAbsent(a.campoCodigo, () => []).add(a);
            }

            final actividadesCampoActual = actividadesPorCampo[_campoActual.codigo] ?? [];

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // 1. BANNER INSTITUCIONAL CABECERA
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: _HeaderBannerInicial(
                      materiaNombre: widget.materiaNombre,
                      gradoNombre: widget.gradoNombre,
                      paraleloNombre: widget.paraleloNombre,
                      turnoNombre: widget.turnoNombre,
                      totalEstudiantes: widget.totalEstudiantes,
                      totalActividades: todasActividades.length,
                    ),
                  ),
                ),

                // 2. SELECTOR DE CAMPOS DE SABERES (4 CAMPOS)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      height: 98,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: CampoInicial.campos.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, i) {
                          final campo = CampoInicial.campos[i];
                          final count = actividadesPorCampo[campo.codigo]?.length ?? 0;
                          final isSelected = i == _campoSeleccionadoIndex;

                          return _CampoSelectorCard(
                            campo: campo,
                            count: count,
                            isSelected: isSelected,
                            onTap: () {
                              setState(() {
                                _campoSeleccionadoIndex = i;
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // 3. DESCRIPCIÓN DEL CAMPO ACTUAL Y ACCIONES (NUEVO / IA)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _campoActual.color.withValues(alpha: isDark ? 0.12 : 0.08),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _campoActual.color.withValues(alpha: isDark ? 0.35 : 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: _campoActual.color,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _campoActual.color.withValues(alpha: 0.4),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(_campoActual.emoji, style: const TextStyle(fontSize: 18)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _campoActual.nombre,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: isDark ? Colors.white : _campoActual.color,
                                      ),
                                    ),
                                    Text(
                                      '${actividadesCampoActual.length} actividad${actividadesCampoActual.length != 1 ? 'es' : ''} lúdica${actividadesCampoActual.length != 1 ? 's' : ''}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white70 : Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _campoActual.descripcion,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              color: isDark ? Colors.white70 : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 14),
                          // Botones de acción
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _abrirFormulario(),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Nueva Actividad'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _campoActual.color,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton.icon(
                                onPressed: _abrirGeneradorIA,
                                icon: const Icon(Icons.auto_awesome_rounded, size: 17, color: Color(0xFFF59E0B)),
                                label: const Text('Gemini IA'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDark
                                      ? const Color(0xFF1E293B)
                                      : Colors.white,
                                  foregroundColor: isDark ? Colors.amber.shade300 : const Color(0xFFB45309),
                                  side: BorderSide(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 4. LISTADO DE ACTIVIDADES DEL CAMPO
                if (actividadesCampoActual.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: _campoActual.color.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(_campoActual.emoji, style: const TextStyle(fontSize: 38)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Sin actividades en este campo',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Agrega juegos, videos o dinámicas para que los niños exploren y aprendan jugando.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _abrirFormulario(),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Crear manual'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _campoActual.color,
                                  side: BorderSide(color: _campoActual.color),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              FilledButton.icon(
                                onPressed: _abrirGeneradorIA,
                                icon: const Icon(Icons.auto_awesome_rounded),
                                label: const Text('Generar con IA'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0288D1),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final act = actividadesCampoActual[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _ActividadInicialCard(
                              actividad: act,
                              isDark: isDark,
                              onEditar: () => _abrirFormulario(actividad: act),
                              onEliminar: () => _confirmarEliminar(act),
                              onAbrirUrl: act.url != null ? () => _abrirUrl(act.url!) : null,
                              onVerInteractivo: act.contenidoInteractivo != null
                                  ? () => _verPreviewInteractivo(act)
                                  : null,
                            ),
                          );
                        },
                        childCount: actividadesCampoActual.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── BANNER INSTITUCIONAL CABECERA ──────────────────────────────────────────
class _HeaderBannerInicial extends StatelessWidget {
  const _HeaderBannerInicial({
    required this.materiaNombre,
    required this.gradoNombre,
    required this.paraleloNombre,
    this.turnoNombre,
    this.totalEstudiantes,
    required this.totalActividades,
  });

  final String materiaNombre;
  final String gradoNombre;
  final String paraleloNombre;
  final String? turnoNombre;
  final int? totalEstudiantes;
  final int totalActividades;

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
              ? const [Color(0xFF312E81), Color(0xFF1E1B4B)]
              : (isDark ? const [Color(0xFFFACC15), Color(0xFFD97706)] : const [Color(0xFF0288D1), Color(0xFF01579B)]),
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: isDark ? 0.25 : 0.3),
            blurRadius: 18,
            offset: const Offset(0, 6),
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
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.child_care_rounded, size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'NIVEL INICIAL',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$totalActividades actividades',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _BadgeItem(icon: Icons.school_rounded, text: '$gradoNombre "$paraleloNombre"'),
              if (turnoNombre != null)
                _BadgeItem(icon: Icons.schedule_rounded, text: 'Turno $turnoNombre'),
              if (totalEstudiantes != null)
                _BadgeItem(icon: Icons.groups_rounded, text: '$totalEstudiantes niños/as'),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeItem extends StatelessWidget {
  const _BadgeItem({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ── SELECTOR DE CAMPOS CARD ────────────────────────────────────────────────
class _CampoSelectorCard extends StatelessWidget {
  const _CampoSelectorCard({
    required this.campo,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final CampoInicial campo;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 140,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected
              ? campo.color.withValues(alpha: isDark ? 0.25 : 0.15)
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? campo.color : theme.dividerColor.withValues(alpha: 0.15),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: campo.color.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(campo.emoji, style: const TextStyle(fontSize: 20)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: campo.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: campo.color,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              campo.nombre,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? campo.color : (isDark ? Colors.white70 : Colors.black87),
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── CARD DE ACTIVIDAD INICIAL ──────────────────────────────────────────────
class _ActividadInicialCard extends StatelessWidget {
  const _ActividadInicialCard({
    required this.actividad,
    required this.isDark,
    required this.onEditar,
    required this.onEliminar,
    this.onAbrirUrl,
    this.onVerInteractivo,
  });

  final ActividadInicial actividad;
  final bool isDark;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;
  final VoidCallback? onAbrirUrl;
  final VoidCallback? onVerInteractivo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = actividad.colorParsed;
    final tipo = actividad.tipo;
    final thumb = actividad.youtubeThumbnail;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: isDark ? 0.1 : 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner visual superior (Thumbnail de YouTube o Fondo con Emoji)
          if (thumb != null)
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    thumb,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.black87,
                      child: const Center(
                        child: Icon(Icons.video_camera_back_rounded, size: 40, color: Colors.white54),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: Center(
                      child: IconButton(
                        iconSize: 52,
                        icon: const Icon(Icons.play_circle_fill_rounded, color: Colors.white),
                        onPressed: onAbrirUrl,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(actividad.emoji, style: const TextStyle(fontSize: 18)),
                    ),
                  ),
                ),
              ],
            )
          else
            Container(
              height: 70,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -10,
                    top: -10,
                    child: CircleAvatar(
                      radius: 35,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: -8,
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  Center(
                    child: Text(actividad.emoji, style: const TextStyle(fontSize: 34)),
                  ),
                ],
              ),
            ),

          // Contenido de la tarjeta
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark ? tipo.color.withValues(alpha: 0.2) : tipo.bgColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: tipo.color.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(tipo.icon, size: 12, color: tipo.color),
                          const SizedBox(width: 4),
                          Text(
                            tipo.label,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: tipo.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (actividad.url != null && actividad.url!.isNotEmpty)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        tooltip: 'Abrir enlace',
                        onPressed: onAbrirUrl,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  actividad.titulo,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                if (actividad.descripcion != null && actividad.descripcion!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    actividad.descripcion!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                ],

                // Indicador de Juego Interactivo
                if (actividad.contenidoInteractivo != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: isDark ? 0.15 : 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.sports_esports_rounded, size: 16, color: color),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Modo: ${actividad.contenidoInteractivo!.tipoInteraccion.toUpperCase()}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ),
                        if (onVerInteractivo != null)
                          InkWell(
                            onTap: onVerInteractivo,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Probar',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 8),

                // Acciones: Editar y Eliminar
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: onEditar,
                      icon: const Icon(Icons.edit_rounded, size: 15),
                      label: const Text('Editar', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                        foregroundColor: color,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                      tooltip: 'Eliminar actividad',
                      onPressed: onEliminar,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── FORMULARIO MODAL NUEVA/EDITAR ACTIVIDAD ────────────────────────────────
class _FormularioActividadModal extends StatefulWidget {
  const _FormularioActividadModal({
    required this.gradoMateriaId,
    required this.campoCodigo,
    required this.campoColor,
    this.actividadAEditar,
    required this.onGuardadoExitoso,
  });

  final int gradoMateriaId;
  final String campoCodigo;
  final Color campoColor;
  final ActividadInicial? actividadAEditar;
  final VoidCallback onGuardadoExitoso;

  @override
  State<_FormularioActividadModal> createState() => _FormularioActividadModalState();
}

class _FormularioActividadModalState extends State<_FormularioActividadModal> {
  final _formKey = GlobalKey<FormState>();
  late TipoActividadInicial _tipo;
  late TextEditingController _tituloCtrl;
  late TextEditingController _descripcionCtrl;
  late TextEditingController _urlCtrl;
  late String _emoji;
  late String _colorFondo;
  bool _guardando = false;

  static const _emojis = [
    '🎨', '🧠', '🏃', '❤️', '🌟', '🌈', '🍎', '🐶', '🐱', '🦁',
    '🎵', '🧩', '🧸', '⚽', '🌸', '☀️', '🚗', '✈️', '🚀', '📚',
  ];

  static const _colores = [
    '#6366F1', '#8B5CF6', '#EC4899', '#EF4444',
    '#F59E0B', '#22C55E', '#0EA5E9', '#14B8A6',
    '#F97316', '#06B6D4', '#84CC16', '#A855F7',
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.actividadAEditar;
    _tipo = a?.tipo ?? TipoActividadInicial.juego;
    _tituloCtrl = TextEditingController(text: a?.titulo ?? '');
    _descripcionCtrl = TextEditingController(text: a?.descripcion ?? '');
    _urlCtrl = TextEditingController(text: a?.url ?? '');
    _emoji = a?.emoji ?? '🎨';
    _colorFondo = a?.colorFondo ?? '#6366F1';
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descripcionCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    try {
      if (widget.actividadAEditar != null && widget.actividadAEditar!.id > 0) {
        await TemarioInicialService.actualizarActividad(
          widget.actividadAEditar!.id,
          tipo: _tipo.valor,
          titulo: _tituloCtrl.text,
          descripcion: _descripcionCtrl.text,
          url: _urlCtrl.text,
          emoji: _emoji,
          colorFondo: _colorFondo,
          contenidoInteractivo: widget.actividadAEditar?.contenidoInteractivo?.toJson(),
        );
      } else {
        await TemarioInicialService.crearActividad(
          gradoMateriaId: widget.gradoMateriaId,
          campoCodigo: widget.campoCodigo,
          tipo: _tipo.valor,
          titulo: _tituloCtrl.text,
          descripcion: _descripcionCtrl.text,
          url: _urlCtrl.text,
          emoji: _emoji,
          colorFondo: _colorFondo,
          contenidoInteractivo: widget.actividadAEditar?.contenidoInteractivo?.toJson(),
        );
      }

      widget.onGuardadoExitoso();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.actividadAEditar != null && widget.actividadAEditar!.id > 0
                  ? 'Actividad actualizada'
                  : 'Actividad lúdica creada',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final esEdicion = widget.actividadAEditar != null && widget.actividadAEditar!.id > 0;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Cabecera
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      esEdicion ? 'Editar Actividad' : 'Nueva Actividad Lúdica',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Selector de tipo
                const Text('Tipo de contenido', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: TipoActividadInicial.values.map((tipo) {
                    final sel = _tipo == tipo;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tipo = tipo),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: sel
                                ? (isDark ? tipo.color.withValues(alpha: 0.25) : tipo.bgColor)
                                : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: sel ? tipo.color : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(tipo.icon, size: 18, color: sel ? tipo.color : Colors.grey),
                              const SizedBox(height: 4),
                              Text(
                                tipo == TipoActividadInicial.actividad
                                    ? 'Lúdica'
                                    : (tipo == TipoActividadInicial.juego ? 'Juego' : tipo.valor),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: sel ? tipo.color : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Título
                TextFormField(
                  controller: _tituloCtrl,
                  decoration: InputDecoration(
                    labelText: 'Título de la actividad *',
                    hintText: 'Ej: Pintando con las manos y texturas',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Ingresa un título' : null,
                ),
                const SizedBox(height: 14),

                // URL (si es video o imagen)
                if (_tipo == TipoActividadInicial.video || _tipo == TipoActividadInicial.imagen) ...[
                  TextFormField(
                    controller: _urlCtrl,
                    decoration: InputDecoration(
                      labelText: _tipo == TipoActividadInicial.video
                          ? 'URL de YouTube *'
                          : 'URL de la imagen *',
                      hintText: _tipo == TipoActividadInicial.video
                          ? 'https://www.youtube.com/watch?v=...'
                          : 'https://...',
                      prefixIcon: const Icon(Icons.link_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Descripción
                TextFormField(
                  controller: _descripcionCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Instrucciones o descripción (opcional)',
                    hintText: 'Describe qué harán los pequeños...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 14),

                // Selector de Emoji
                const Text('Emoji representativo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _emojis.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, i) {
                      final em = _emojis[i];
                      final sel = _emoji == em;
                      return GestureDetector(
                        onTap: () => setState(() => _emoji = em),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: sel ? widget.campoColor.withValues(alpha: 0.15) : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: sel ? widget.campoColor : Colors.grey.withValues(alpha: 0.2),
                              width: sel ? 2 : 1,
                            ),
                          ),
                          child: Center(
                            child: Text(em, style: const TextStyle(fontSize: 18)),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),

                // Selector de Color
                const Text('Color de tarjeta', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _colores.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final hex = _colores[i];
                      final c = Color(int.parse('0xFF${hex.replaceAll('#', '')}'));
                      final sel = _colorFondo == hex;
                      return GestureDetector(
                        onTap: () => setState(() => _colorFondo = hex),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sel ? Colors.white : Colors.transparent,
                              width: 2.5,
                            ),
                            boxShadow: sel
                                ? [
                                    BoxShadow(
                                      color: c.withValues(alpha: 0.5),
                                      blurRadius: 6,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // Botones Guardar / Cancelar
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: _guardando ? null : () => Navigator.pop(context),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _guardando ? null : _guardar,
                        icon: _guardando
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save_rounded),
                        label: Text(_guardando ? 'Guardando...' : (esEdicion ? 'Guardar Cambios' : 'Agregar')),
                        style: FilledButton.styleFrom(
                          backgroundColor: widget.campoColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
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

// ── GENERADOR CON IA MODAL (GEMINI) ─────────────────────────────────────────
class _GeneradorActividadesIAModal extends StatefulWidget {
  const _GeneradorActividadesIAModal({
    required this.campoCodigo,
    required this.campoNombre,
    required this.gradoNombre,
    required this.campoColor,
    required this.onPropuestaSeleccionada,
  });

  final String campoCodigo;
  final String campoNombre;
  final String gradoNombre;
  final Color campoColor;
  final ValueChanged<PropuestaActividadIA> onPropuestaSeleccionada;

  @override
  State<_GeneradorActividadesIAModal> createState() => _GeneradorActividadesIAModalState();
}

class _GeneradorActividadesIAModalState extends State<_GeneradorActividadesIAModal> {
  final _temaCtrl = TextEditingController();
  String _formato = 'juego';
  String _tipoJuego = 'mixto';
  final int _cantidad = 3;
  bool _generando = false;
  List<PropuestaActividadIA> _propuestas = [];

  static const _sugerencias = [
    'Los animales de la granja y sus sonidos',
    'Los colores primarios y las figuras geométricas',
    'Las partes de mi cuerpo y los cinco sentidos',
    'Mi familia, mis amigos y el compartir',
    'El cuidado del agua y las plantitas',
    'Los números del 1 al 5 jugando',
  ];

  @override
  void dispose() {
    _temaCtrl.dispose();
    super.dispose();
  }

  Future<void> _generar({String? temaDirecto}) async {
    final t = temaDirecto ?? _temaCtrl.text;
    if (t.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor escribe o selecciona un tema')),
      );
      return;
    }

    setState(() => _generando = true);
    try {
      final res = await TemarioInicialService.generarActividadesIA(
        campoCodigo: widget.campoCodigo,
        campoNombre: widget.campoNombre,
        tema: t.trim(),
        gradoNombre: widget.gradoNombre,
        formato: _formato,
        tipoJuego: _tipoJuego,
        cantidad: _cantidad,
      );
      setState(() => _propuestas = res);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✨ Gemini generó ${res.length} propuestas mágicas!'),
            backgroundColor: const Color(0xFF0288D1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al generar con IA: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Cabecera con degradado
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark ? const [Color(0xFFFACC15), Color(0xFFD97706)] : const [Color(0xFF0288D1), Color(0xFF01579B)],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gemini IA para Nivel Inicial',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Crea actividades lúdicas personalizadas al instante',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Contenido con scroll
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Text('Tema o idea central', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _temaCtrl,
                    decoration: InputDecoration(
                      hintText: 'Ej: El arcoíris y mezclar colores',
                      prefixIcon: const Icon(Icons.lightbulb_outline_rounded),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.send_rounded),
                        onPressed: _generando ? null : () => _generar(),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Sugerencias rápidas
                  const Text('💡 Sugerencias populares:', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _sugerencias.map((sug) {
                      return ActionChip(
                        label: Text(sug, style: const TextStyle(fontSize: 11)),
                        avatar: const Text('✨', style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          _temaCtrl.text = sug;
                          _generar(temaDirecto: sug);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Opciones de generación
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _formato,
                          decoration: InputDecoration(
                            labelText: 'Formato',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'juego', child: Text('Minijuego')),
                            DropdownMenuItem(value: 'actividad', child: Text('Actividad')),
                          ],
                          onChanged: (v) => setState(() => _formato = v ?? 'juego'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _tipoJuego,
                          decoration: InputDecoration(
                            labelText: 'Tipo de Dinámica',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'mixto', child: Text('Mixto')),
                            DropdownMenuItem(value: 'memorama', child: Text('Memorama')),
                            DropdownMenuItem(value: 'adivinanza', child: Text('Adivinanza')),
                            DropdownMenuItem(value: 'arrastrar', child: Text('Arrastrar')),
                            DropdownMenuItem(value: 'tarjetas', child: Text('Tarjetas')),
                          ],
                          onChanged: (v) => setState(() => _tipoJuego = v ?? 'mixto'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Botón Generar
                  FilledButton.icon(
                    onPressed: _generando ? null : () => _generar(),
                    icon: _generando
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(_generando ? 'Gemini está pensando...' : 'Generar Actividades con IA'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0288D1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),

                  // Propuestas generadas
                  if (_propuestas.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Text(
                          'Propuestas generadas por IA',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        Chip(
                          label: Text('${_propuestas.length} ideas'),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._propuestas.map((p) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(p.emoji, style: const TextStyle(fontSize: 26)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.titulo,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          p.tipo.label,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: p.tipo.color,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                p.descripcion,
                                style: const TextStyle(fontSize: 12, height: 1.3),
                              ),
                              if (p.contenidoInteractivo != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Instrucción: ${p.contenidoInteractivo!.instruccion}',
                                        style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                                      ),
                                      if (p.contenidoInteractivo!.elementos.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text(
                                            'Elementos: ${p.contenidoInteractivo!.elementos.map((e) => "${e.emoji} ${e.nombre}").join(", ")}',
                                            style: const TextStyle(fontSize: 11),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.icon(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    widget.onPropuestaSeleccionada(p);
                                  },
                                  icon: const Icon(Icons.check_rounded, size: 16),
                                  label: const Text('Usar esta propuesta', style: TextStyle(fontSize: 12)),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF10B981),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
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

// ── PREVIEW DE CONTENIDO INTERACTIVO DIALOG ────────────────────────────────
class _PreviewInteractivoDialog extends StatelessWidget {
  const _PreviewInteractivoDialog({
    required this.actividad,
    required this.contenido,
  });

  final ActividadInicial actividad;
  final ContenidoInteractivoInicial contenido;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Text(actividad.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              actividad.titulo,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.blue, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      contenido.instruccion.isNotEmpty
                          ? contenido.instruccion
                          : 'Dinámica interactiva pensada para los pequeños.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Elementos (${contenido.elementos.length}):',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: contenido.elementos.map((el) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(el.emoji, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 6),
                      Text(el.nombre, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                );
              }).toList(),
            ),
            if (contenido.retoEnCasa != null && contenido.retoEnCasa!.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('🏡 Reto en casa:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(contenido.retoEnCasa!, style: const TextStyle(fontSize: 12)),
            ],
            if (contenido.recompensa != null && contenido.recompensa!.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('🎁 Recompensa:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(contenido.recompensa!, style: const TextStyle(fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
