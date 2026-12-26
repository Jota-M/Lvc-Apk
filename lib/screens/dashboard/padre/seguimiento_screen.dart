import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../models/seguimiento.dart';
import '../../../providers/hijos_provider.dart';
import '../../../providers/seguimiento_provider.dart';

const _meses = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

String _fechaCorta(DateTime f) => '${f.day} ${_meses[f.month - 1]} ${f.year}';

Color _colorNivel(NivelRelevancia nivel) {
  switch (nivel) {
    case NivelRelevancia.urgente:
      return const Color(0xFFDC2626);
    case NivelRelevancia.requiereAtencion:
      return const Color(0xFFD97706);
    case NivelRelevancia.informativo:
      return const Color(0xFF2563EB);
  }
}

IconData _iconoNivel(NivelRelevancia nivel) {
  switch (nivel) {
    case NivelRelevancia.urgente:
      return Icons.error_rounded;
    case NivelRelevancia.requiereAtencion:
      return Icons.warning_rounded;
    case NivelRelevancia.informativo:
      return Icons.info_rounded;
  }
}

/// Igual que FiltroNivel en la web (page.tsx de seguimiento).
enum _FiltroNivel { todos, noLeidos, urgente, requiereAtencion, informativo }

/// Seguimiento pedagógico — observaciones de comportamiento/conducta que
/// los docentes registran en clase. Mismo flujo que la web: selector de
/// hijo con chips (solo si hay más de uno) + panel de observaciones del
/// hijo activo, sin pantalla intermedia de "elegí un hijo".
class SeguimientoScreen extends ConsumerStatefulWidget {
  const SeguimientoScreen({super.key, this.hijoInicial});

  final Hijo? hijoInicial;

  @override
  ConsumerState<SeguimientoScreen> createState() => _SeguimientoScreenState();
}

class _SeguimientoScreenState extends ConsumerState<SeguimientoScreen> {
  int? _hijoActivoId;

  @override
  void initState() {
    super.initState();
    _hijoActivoId = widget.hijoInicial?.estudianteId;
  }

  @override
  Widget build(BuildContext context) {
    final hijosAsync = ref.watch(hijosProvider);
    final hijoFijo = widget.hijoInicial;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          hijoFijo != null
              ? 'Seguimiento · ${hijoFijo.nombres}'
              : 'Seguimiento',
        ),
      ),
      body: hijoFijo != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _PanelObservaciones(hijo: hijoFijo),
              ],
            )
          : hijosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text(
                  'No se pudo cargar: $e',
                  textAlign: TextAlign.center,
                ),
              ),
              data: (hijos) {
                if (hijos.isEmpty) {
                  return const Center(
                    child: Text('No hay hijos vinculados a tu cuenta.'),
                  );
                }
                _hijoActivoId ??= hijos.first.estudianteId;
                final hijoActivo = hijos.firstWhere(
                  (h) => h.estudianteId == _hijoActivoId,
                  orElse: () => hijos.first,
                );

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (hijos.length > 1) ...[
                      _SelectorHijo(
                        hijos: hijos,
                        activoId: hijoActivo.estudianteId,
                        onSeleccionar: (id) =>
                            setState(() => _hijoActivoId = id),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _PanelObservaciones(hijo: hijoActivo),
                  ],
                );
              },
            ),
    );
  }
}

class _SelectorHijo extends StatelessWidget {
  const _SelectorHijo({required this.hijos, required this.activoId, required this.onSeleccionar});
  final List<Hijo> hijos;
  final int activoId;
  final ValueChanged<int> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final marca = isDark ? const Color(0xFFA78BFA) : const Color(0xFF8B5CF6);

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: hijos.map((hijo) {
        final activo = hijo.estudianteId == activoId;
        final iniciales = '${hijo.nombres.isNotEmpty ? hijo.nombres[0] : ''}${hijo.apellidos.isNotEmpty ? hijo.apellidos[0] : ''}';

        return Material(
          color: activo ? marca.withValues(alpha: isDark ? 0.15 : 0.06) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onSeleccionar(hijo.estudianteId),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: activo ? marca : theme.dividerColor.withValues(alpha: 0.25), width: activo ? 2 : 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: activo ? marca : theme.colorScheme.onSurface.withValues(alpha: 0.08),
                    backgroundImage: hijo.fotoUrl != null ? NetworkImage(hijo.fotoUrl!) : null,
                    child: hijo.fotoUrl == null
                        ? Text(iniciales, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white))
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(hijo.nombres.split(' ').first, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      if (hijo.grado != null)
                        Text(
                          '${hijo.grado}${hijo.paralelo != null ? ' "${hijo.paralelo}"' : ''}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface.withValues(alpha: 0.55)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _PanelObservaciones extends ConsumerStatefulWidget {
  const _PanelObservaciones({required this.hijo});
  final Hijo hijo;

  @override
  ConsumerState<_PanelObservaciones> createState() => _PanelObservacionesState();
}

class _PanelObservacionesState extends ConsumerState<_PanelObservaciones> {
  _FiltroNivel _filtro = _FiltroNivel.todos;

  @override
  void didUpdateWidget(covariant _PanelObservaciones oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Al cambiar de hijo, volvemos a "Todas" — igual criterio que tener
    // un state fresco por hijo en la web (key={hijoActivo.estudiante_id}).
    if (oldWidget.hijo.estudianteId != widget.hijo.estudianteId) {
      _filtro = _FiltroNivel.todos;
    }
  }

  List<ObservacionHijo> _filtrar(List<ObservacionHijo> obs) {
    switch (_filtro) {
      case _FiltroNivel.todos:
        return obs;
      case _FiltroNivel.noLeidos:
        return obs.where((o) => !o.yaLeido).toList();
      case _FiltroNivel.urgente:
        return obs.where((o) => o.nivelRelevancia == NivelRelevancia.urgente).toList();
      case _FiltroNivel.requiereAtencion:
        return obs.where((o) => o.nivelRelevancia == NivelRelevancia.requiereAtencion).toList();
      case _FiltroNivel.informativo:
        return obs.where((o) => o.nivelRelevancia == NivelRelevancia.informativo).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dataAsync = ref.watch(observacionesHijoProvider(widget.hijo.estudianteId));

    return dataAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(child: Text('No se pudo cargar: $e', textAlign: TextAlign.center)),
      ),
      data: (data) {
        final obs = data.observaciones;
        final urgentes = obs.where((o) => o.nivelRelevancia == NivelRelevancia.urgente).length;
        final requierenAtencion = obs.where((o) => o.nivelRelevancia == NivelRelevancia.requiereAtencion).length;
        final informativos = obs.where((o) => o.nivelRelevancia == NivelRelevancia.informativo).length;
        final filtradas = _filtrar(obs);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (urgentes > 0) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [const Color(0xFFDC2626).withValues(alpha: 0.2), const Color(0xFFDC2626).withValues(alpha: 0.1)]
                        : [const Color(0xFFFEE2E2), const Color(0xFFFFF1F2)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFDC2626).withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_rounded, color: Color(0xFFDC2626), size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Requiere tu atención',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFFDC2626))),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.hijo.nombres} tiene $urgentes observación${urgentes > 1 ? 'es urgentes' : ' urgente'}. Revisala y confirmá la lectura.',
                            style: const TextStyle(fontSize: 12.5, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (obs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Column(
                  children: [
                    Text('Todo en orden', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
                    const SizedBox(height: 4),
                    Text(
                      'No hay observaciones registradas para ${widget.hijo.nombres} en este período.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.45)),
                    ),
                  ],
                ),
              )
            else ...[
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _ChipFiltro(
                    label: 'Todas',
                    count: obs.length,
                    activo: _filtro == _FiltroNivel.todos,
                    color: theme.colorScheme.onSurface,
                    onTap: () => setState(() => _filtro = _FiltroNivel.todos),
                  ),
                  if (data.noLeidas > 0)
                    _ChipFiltro(
                      label: 'Sin leer',
                      count: data.noLeidas,
                      activo: _filtro == _FiltroNivel.noLeidos,
                      color: const Color(0xFF8B5CF6),
                      onTap: () => setState(() => _filtro = _FiltroNivel.noLeidos),
                    ),
                  if (urgentes > 0)
                    _ChipFiltro(
                      label: 'Urgentes',
                      count: urgentes,
                      activo: _filtro == _FiltroNivel.urgente,
                      color: const Color(0xFFDC2626),
                      onTap: () => setState(() => _filtro = _FiltroNivel.urgente),
                    ),
                  if (requierenAtencion > 0)
                    _ChipFiltro(
                      label: 'Atención',
                      count: requierenAtencion,
                      activo: _filtro == _FiltroNivel.requiereAtencion,
                      color: const Color(0xFFD97706),
                      onTap: () => setState(() => _filtro = _FiltroNivel.requiereAtencion),
                    ),
                  if (informativos > 0)
                    _ChipFiltro(
                      label: 'Informativo',
                      count: informativos,
                      activo: _filtro == _FiltroNivel.informativo,
                      color: const Color(0xFF2563EB),
                      onTap: () => setState(() => _filtro = _FiltroNivel.informativo),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (filtradas.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('No hay observaciones con este filtro.',
                        style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
                  ),
                )
              else
                Column(
                  children: filtradas
                      .map((o) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ObservacionCard(
                      obs: o,
                      estudianteId: widget.hijo.estudianteId,
                      padreFamiliaId: widget.hijo.padreFamiliaId!,
                    ),
                  ))
                      .toList(),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _ChipFiltro extends StatelessWidget {
  const _ChipFiltro({required this.label, required this.count, required this.activo, required this.color, required this.onTap});
  final String label;
  final int count;
  final bool activo;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: activo ? color.withValues(alpha: 0.14) : Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: activo ? color : theme.dividerColor.withValues(alpha: 0.3)),
          ),
          child: Text(
            count > 0 ? '$label ($count)' : label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: activo ? color : theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
      ),
    );
  }
}

class _ObservacionCard extends ConsumerStatefulWidget {
  const _ObservacionCard({required this.obs, required this.estudianteId, required this.padreFamiliaId});
  final ObservacionHijo obs;
  final int estudianteId;
  final int padreFamiliaId;

  @override
  ConsumerState<_ObservacionCard> createState() => _ObservacionCardState();
}

class _ObservacionCardState extends ConsumerState<_ObservacionCard> {
  late bool _expandido = !widget.obs.yaLeido;
  bool _mostrarComentario = false;
  final _comentarioCtrl = TextEditingController();
  bool _acusando = false;

  @override
  void dispose() {
    _comentarioCtrl.dispose();
    super.dispose();
  }

  Future<void> _acusar() async {
    setState(() => _acusando = true);
    try {
      await acusarReciboObservacion(
        ref,
        observacionId: widget.obs.id,
        estudianteId: widget.estudianteId,
        padreFamiliaId: widget.padreFamiliaId,
        comentario: _comentarioCtrl.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Confirmado — el docente sabrá que lo leíste')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo confirmar la lectura')),
        );
      }
    } finally {
      if (mounted) setState(() => _acusando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final obs = widget.obs;
    final color = _colorNivel(obs.nivelRelevancia);
    final categoriaColor = obs.categoriaColor != null
        ? Color(int.tryParse(obs.categoriaColor!.replaceFirst('#', '0xFF')) ?? 0xFF888888)
        : theme.colorScheme.onSurface.withValues(alpha: 0.5);

    return Material(
      color: obs.yaLeido
          ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _expandido = !_expandido),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border(left: BorderSide(color: color, width: 4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: categoriaColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(11)),
                      child: Icon(_iconoNivel(obs.nivelRelevancia), color: color, size: 19),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 5,
                            children: [
                              _Chip(texto: obs.categoriaNombre, color: categoriaColor),
                              _Chip(texto: obs.nivelRelevancia.etiqueta, color: color),
                              if (obs.yaLeido)
                                _Chip(texto: 'Leído', color: const Color(0xFF16A34A), icono: Icons.check_circle_rounded),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            obs.descripcion,
                            maxLines: _expandido ? null : 2,
                            overflow: _expandido ? null : TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_expandido) ...[
                Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.2)),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _MetaDato(icon: Icons.calendar_today_rounded, label: 'Fecha del hecho', valor: _fechaCorta(obs.fechaOcurrencia)),
                          _MetaDato(icon: Icons.person_rounded, label: 'Registrado por', valor: obs.docenteNombre),
                          if (obs.materiaNombre != null)
                            _MetaDato(icon: Icons.school_rounded, label: 'Materia', valor: obs.materiaNombre!),
                        ],
                      ),
                      if (obs.comentarioPadre != null && obs.comentarioPadre!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.1 : 0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.chat_bubble_rounded, size: 12, color: Color(0xFF8B5CF6)),
                                  SizedBox(width: 5),
                                  Text('Tu comentario', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF8B5CF6))),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(obs.comentarioPadre!, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                            ],
                          ),
                        ),
                      ],
                      if (!obs.yaLeido) ...[
                        const SizedBox(height: 14),
                        if (_mostrarComentario) ...[
                          TextField(
                            controller: _comentarioCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              isDense: true,
                              border: OutlineInputBorder(),
                              hintText: 'Dejá un comentario para el docente (opcional)...',
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: _acusando ? null : _acusar,
                              icon: _acusando
                                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.mark_email_read_rounded, size: 16),
                              label: Text(_acusando ? 'Confirmando...' : 'Confirmar lectura'),
                              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8B5CF6)),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => setState(() => _mostrarComentario = !_mostrarComentario),
                              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                              label: Text(_mostrarComentario ? 'Sin comentario' : 'Agregar comentario'),
                              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF8B5CF6)),
                            ),
                          ],
                        ),
                      ] else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A).withValues(alpha: isDark ? 0.1 : 0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF16A34A).withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF16A34A)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  obs.fechaLectura != null
                                      ? 'Confirmaste la lectura el ${_fechaCorta(obs.fechaLectura!)}.'
                                      : 'Confirmaste la lectura de esta observación.',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF16A34A)),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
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

class _Chip extends StatelessWidget {
  const _Chip({required this.texto, required this.color, this.icono});
  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Text(texto, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

class _MetaDato extends StatelessWidget {
  const _MetaDato({required this.icon, required this.label, required this.valor});
  final IconData icon;
  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.45))),
            Text(valor, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          ],
        ),
      ],
    );
  }
}