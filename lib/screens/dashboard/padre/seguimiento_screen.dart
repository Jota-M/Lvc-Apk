import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../models/seguimiento.dart';
import '../../../providers/hijos_provider.dart';
import '../../../providers/seguimiento_provider.dart';
import '../../../widgets/selector_hijos_layout.dart';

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

String _subtituloHijo(Hijo hijo) {
  final gradoParalelo = [hijo.grado, hijo.paralelo]
      .where((e) => e != null && e.trim().isNotEmpty)
      .join(' - ');
  return [hijo.nombreCorto, if (gradoParalelo.isNotEmpty) gradoParalelo]
      .join(' · ');
}

enum _FiltroNivel { todos, noLeidos, urgente, requiereAtencion, informativo }

/// Seguimiento pedagógico — observaciones de comportamiento/conducta con
/// el estilo unificado del módulo de padres (claro celeste / oscuro ámbar).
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
    final p = SelectorHijosPalette.of(context);
    final hijosAsync = ref.watch(hijosProvider);
    final hijoFijo = widget.hijoInicial;
    final subtitulo = hijoFijo != null
        ? _subtituloHijo(hijoFijo)
        : 'Comportamiento en clase';

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Seguimiento',
                subtitulo: subtitulo,
                trailingIcon: Icons.visibility_rounded,
              ),
              Expanded(
                child: hijoFijo != null
                    ? RefreshIndicator(
                        color: p.accent,
                        onRefresh: () => ref
                            .refresh(
                              observacionesHijoProvider(hijoFijo.estudianteId)
                                  .future,
                            )
                            .then((_) {}, onError: (_) {}),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                          children: [
                            _PanelObservaciones(hijo: hijoFijo),
                          ],
                        ),
                      )
                    : hijosAsync.when(
                        loading: () => Center(
                          child: CircularProgressIndicator(color: p.accent),
                        ),
                        error: (e, _) => SelectorHijosStateCard(
                          icon: Icons.error_outline_rounded,
                          mensaje: 'No se pudo cargar la información.',
                          onRetry: () => ref.invalidate(hijosProvider),
                        ),
                        data: (hijos) {
                          if (hijos.isEmpty) {
                            return const SelectorHijosStateCard(
                              icon: Icons.family_restroom_outlined,
                              mensaje: 'No hay hijos vinculados a tu cuenta.',
                            );
                          }
                          _hijoActivoId ??= hijos.first.estudianteId;
                          final hijoActivo = hijos.firstWhere(
                            (h) => h.estudianteId == _hijoActivoId,
                            orElse: () => hijos.first,
                          );

                          return RefreshIndicator(
                            color: p.accent,
                            onRefresh: () => ref
                                .refresh(
                                  observacionesHijoProvider(
                                    hijoActivo.estudianteId,
                                  ).future,
                                )
                                .then((_) {}, onError: (_) {}),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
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
                            ),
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

class _SelectorHijo extends StatelessWidget {
  const _SelectorHijo({
    required this.hijos,
    required this.activoId,
    required this.onSeleccionar,
  });
  final List<Hijo> hijos;
  final int activoId;
  final ValueChanged<int> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final badgeFg = p.accent.computeLuminance() > 0.55
        ? const Color(0xFF0A0A0A)
        : Colors.white;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: hijos.map((hijo) {
        final activo = hijo.estudianteId == activoId;
        final iniciales =
            '${hijo.nombres.isNotEmpty ? hijo.nombres[0] : ''}${hijo.apellidos.isNotEmpty ? hijo.apellidos[0] : ''}';

        return Material(
          color: activo
              ? Color.alphaBlend(
                  p.accent.withValues(alpha: p.isDark ? 0.16 : 0.08),
                  p.cardBg,
                )
              : p.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: activo
                  ? p.accent
                  : (p.isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : p.accent.withValues(alpha: 0.16)),
              width: activo ? 1.6 : 1.0,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onSeleccionar(hijo.estudianteId),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: activo
                        ? p.accent
                        : p.accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
                    backgroundImage: hijo.fotoUrl != null
                        ? NetworkImage(hijo.fotoUrl!)
                        : null,
                    child: hijo.fotoUrl == null
                        ? Text(
                            iniciales,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: activo
                                  ? badgeFg
                                  : (p.isDark ? p.accent : p.accentDark),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hijo.nombres.split(' ').first,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: p.titleColor,
                        ),
                      ),
                      if (hijo.grado != null)
                        Text(
                          '${hijo.grado}${hijo.paralelo != null ? ' "${hijo.paralelo}"' : ''}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.subtitleColor,
                          ),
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
  ConsumerState<_PanelObservaciones> createState() =>
      _PanelObservacionesState();
}

class _PanelObservacionesState extends ConsumerState<_PanelObservaciones> {
  _FiltroNivel _filtro = _FiltroNivel.todos;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(observacionesHijoProvider(widget.hijo.estudianteId));
    });
  }

  @override
  void didUpdateWidget(covariant _PanelObservaciones oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hijo.estudianteId != widget.hijo.estudianteId) {
      _filtro = _FiltroNivel.todos;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.invalidate(observacionesHijoProvider(widget.hijo.estudianteId));
      });
    }
  }

  List<ObservacionHijo> _filtrar(List<ObservacionHijo> obs) {
    switch (_filtro) {
      case _FiltroNivel.todos:
        return obs;
      case _FiltroNivel.noLeidos:
        return obs.where((o) => !o.yaLeido).toList();
      case _FiltroNivel.urgente:
        return obs
            .where((o) => o.nivelRelevancia == NivelRelevancia.urgente)
            .toList();
      case _FiltroNivel.requiereAtencion:
        return obs
            .where((o) => o.nivelRelevancia == NivelRelevancia.requiereAtencion)
            .toList();
      case _FiltroNivel.informativo:
        return obs
            .where((o) => o.nivelRelevancia == NivelRelevancia.informativo)
            .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final dataAsync =
        ref.watch(observacionesHijoProvider(widget.hijo.estudianteId));

    return dataAsync.when(
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator(color: p.accent)),
      ),
      error: (e, _) => SelectorHijosStateCard(
        icon: Icons.error_outline_rounded,
        mensaje: 'No se pudieron cargar las observaciones.',
        onRetry: () => ref.invalidate(
          observacionesHijoProvider(widget.hijo.estudianteId),
        ),
      ),
      data: (data) {
        final obs = data.observaciones;
        final urgentes = obs
            .where((o) => o.nivelRelevancia == NivelRelevancia.urgente)
            .length;
        final requierenAtencion = obs
            .where((o) => o.nivelRelevancia == NivelRelevancia.requiereAtencion)
            .length;
        final informativos = obs
            .where((o) => o.nivelRelevancia == NivelRelevancia.informativo)
            .length;
        final filtradas = _filtrar(obs);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (urgentes > 0) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    const Color(0xFFDC2626).withValues(
                      alpha: p.isDark ? 0.16 : 0.06,
                    ),
                    p.cardBg,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.35),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: p.isDark
                          ? Colors.black.withValues(alpha: 0.30)
                          : const Color(0xFFDC2626).withValues(alpha: 0.07),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(
                          alpha: p.isDark ? 0.24 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.error_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Requiere tu atención',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.hijo.nombreCorto} tiene $urgentes observación${urgentes > 1 ? 'es urgentes' : ' urgente'}. Revisala y confirmá la lectura.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.38,
                              color: p.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (obs.isEmpty)
              SelectorHijosStateCard(
                icon: Icons.verified_user_outlined,
                mensaje:
                    'Todo en orden. No hay observaciones registradas para ${widget.hijo.nombreCorto} en este período.',
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PadreFilterPill(
                    label: 'Todas (${obs.length})',
                    selected: _filtro == _FiltroNivel.todos,
                    onTap: () => setState(() => _filtro = _FiltroNivel.todos),
                  ),
                  if (data.noLeidas > 0)
                    PadreFilterPill(
                      label: 'Sin leer (${data.noLeidas})',
                      selected: _filtro == _FiltroNivel.noLeidos,
                      activeColor: p.accent,
                      onTap: () =>
                          setState(() => _filtro = _FiltroNivel.noLeidos),
                    ),
                  if (urgentes > 0)
                    PadreFilterPill(
                      label: 'Urgentes ($urgentes)',
                      selected: _filtro == _FiltroNivel.urgente,
                      activeColor: const Color(0xFFDC2626),
                      onTap: () =>
                          setState(() => _filtro = _FiltroNivel.urgente),
                    ),
                  if (requierenAtencion > 0)
                    PadreFilterPill(
                      label: 'Atención ($requierenAtencion)',
                      selected: _filtro == _FiltroNivel.requiereAtencion,
                      activeColor: const Color(0xFFD97706),
                      onTap: () => setState(
                        () => _filtro = _FiltroNivel.requiereAtencion,
                      ),
                    ),
                  if (informativos > 0)
                    PadreFilterPill(
                      label: 'Informativo ($informativos)',
                      selected: _filtro == _FiltroNivel.informativo,
                      activeColor: const Color(0xFF2563EB),
                      onTap: () =>
                          setState(() => _filtro = _FiltroNivel.informativo),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (filtradas.isEmpty)
                const SelectorHijosStateCard(
                  icon: Icons.filter_list_off_rounded,
                  mensaje: 'No hay observaciones con este filtro.',
                )
              else
                Column(
                  children: filtradas
                      .map(
                        (o) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ObservacionCard(
                            obs: o,
                            estudianteId: widget.hijo.estudianteId,
                            padreFamiliaId: widget.hijo.padreFamiliaId,
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _ObservacionCard extends ConsumerStatefulWidget {
  const _ObservacionCard({
    required this.obs,
    required this.estudianteId,
    required this.padreFamiliaId,
  });
  final ObservacionHijo obs;
  final int estudianteId;
  final int? padreFamiliaId;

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
          const SnackBar(
            content: Text('Confirmado — el docente sabrá que lo leíste'),
          ),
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
    final p = SelectorHijosPalette.of(context);
    final obs = widget.obs;
    final color = _colorNivel(obs.nivelRelevancia);
    final categoriaColor = obs.categoriaColor != null
        ? Color(
            int.tryParse(obs.categoriaColor!.replaceFirst('#', '0xFF')) ??
                0xFF0288D1,
          )
        : p.accent;
    final borderColor = obs.yaLeido
        ? (p.isDark
            ? Colors.white.withValues(alpha: 0.14)
            : p.accent.withValues(alpha: 0.12))
        : color.withValues(alpha: 0.42);
    final accentFg = p.accent.computeLuminance() > 0.55
        ? const Color(0xFF0A0A0A)
        : Colors.white;
    final accentText = p.isDark ? p.accent : p.accentDark;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.34)
                : const Color(0xFF0288D1).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: p.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor, width: obs.yaLeido ? 1.0 : 1.3),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _expandido = !_expandido),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: p.isDark ? 0.22 : 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        _iconoNivel(obs.nivelRelevancia),
                        color: color,
                        size: 20,
                      ),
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
                              _Chip(
                                texto: obs.categoriaNombre,
                                color: categoriaColor,
                              ),
                              _Chip(
                                texto: obs.nivelRelevancia.etiqueta,
                                color: color,
                              ),
                              if (obs.yaLeido)
                                const _Chip(
                                  texto: 'Leído',
                                  color: Color(0xFF10B981),
                                  icono: Icons.check_circle_rounded,
                                ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            obs.descripcion,
                            maxLines: _expandido ? null : 2,
                            overflow: _expandido ? null : TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.2,
                              height: 1.42,
                              color: p.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _expandido
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20,
                      color: p.subtitleColor,
                    ),
                  ],
                ),
              ),
              if (_expandido) ...[
                Divider(
                  height: 1,
                  color: p.isDark
                      ? Colors.white.withValues(alpha: 0.10)
                      : const Color(0xFFE3ECF5),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _MetaDato(
                            icon: Icons.calendar_today_rounded,
                            label: 'Fecha del hecho',
                            valor: _fechaCorta(obs.fechaOcurrencia),
                          ),
                          _MetaDato(
                            icon: Icons.person_rounded,
                            label: 'Registrado por',
                            valor: obs.docenteNombre,
                          ),
                          if (obs.materiaNombre != null)
                            _MetaDato(
                              icon: Icons.school_rounded,
                              label: 'Materia',
                              valor: obs.materiaNombre!,
                            ),
                        ],
                      ),
                      if (obs.comentarioPadre != null &&
                          obs.comentarioPadre!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.accent.withValues(
                              alpha: p.isDark ? 0.12 : 0.06,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.accent.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.chat_bubble_rounded,
                                    size: 12,
                                    color: accentText,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Tu comentario',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: accentText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                obs.comentarioPadre!,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: p.titleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (!obs.yaLeido) ...[
                        const SizedBox(height: 14),
                        if (_mostrarComentario) ...[
                          Container(
                            decoration: BoxDecoration(
                              color: p.isDark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : const Color(0xFFF3F7FC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: p.accent.withValues(alpha: 0.25),
                              ),
                            ),
                            child: TextField(
                              controller: _comentarioCtrl,
                              maxLines: 3,
                              style: TextStyle(
                                fontSize: 13,
                                color: p.titleColor,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.all(12),
                                hintText:
                                    'Dejá un comentario para el docente (opcional)...',
                                hintStyle: TextStyle(
                                  fontSize: 12.5,
                                  color: p.subtitleColor.withValues(alpha: 0.7),
                                ),
                              ),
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
                                  ? SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: accentFg,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.mark_email_read_rounded,
                                      size: 16,
                                    ),
                              label: Text(
                                _acusando
                                    ? 'Confirmando...'
                                    : 'Confirmar lectura',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: p.accent,
                                foregroundColor: accentFg,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => setState(
                                () => _mostrarComentario = !_mostrarComentario,
                              ),
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 16,
                              ),
                              label: Text(
                                _mostrarComentario
                                    ? 'Sin comentario'
                                    : 'Agregar comentario',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accentText,
                                side: BorderSide(
                                  color: p.accent.withValues(alpha: 0.35),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(
                              alpha: p.isDark ? 0.14 : 0.08,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF10B981).withValues(
                                alpha: 0.28,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: Color(0xFF10B981),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  obs.fechaLectura != null
                                      ? 'Confirmaste la lectura el ${_fechaCorta(obs.fechaLectura!)}.'
                                      : 'Confirmaste la lectura de esta observación.',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF10B981),
                                  ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 11, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            texto,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaDato extends StatelessWidget {
  const _MetaDato({
    required this.icon,
    required this.label,
    required this.valor,
  });
  final IconData icon;
  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: p.subtitleColor.withValues(alpha: 0.7)),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 9.5, color: p.subtitleColor),
              ),
              Text(
                valor,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.titleColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
