import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/hijo.dart';
import '../../../models/notas_docente.dart' show dimensionesConfig;
import '../../../models/padre_tareas.dart';
import '../../../providers/padre_notas_provider.dart';
import '../../../providers/padre_tareas_provider.dart';

const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String? _formatFechaCorta(String? f) {
  if (f == null) return null;
  try {
    final d = DateTime.parse(f);
    return '${d.day} ${_meses[d.month - 1]} ${d.year}';
  } catch (_) {
    return f;
  }
}

/// Tareas/evaluaciones de un hijo puntual — reusa el mismo selector de
/// trimestre que NotasScreen (periodosEvaluacionHijoProvider) y replica
/// el diseño de TareasHijo.tsx: 4 tarjetas de resumen clickeables como
/// filtro, búsqueda + selector de materia, y lista de cards expandibles.
class TareasScreen extends ConsumerWidget {
  const TareasScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (hijo.periodoAcademicoId == null || hijo.matriculaId == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Tareas · ${hijo.nombres}')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Este estudiante no tiene una matrícula activa en el período actual.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final periodosAsync = ref.watch(
      periodosEvaluacionHijoProvider(hijo.periodoAcademicoId!),
    );
    final periodoSeleccionado = ref.watch(
      periodoSeleccionadoHijoProvider(hijo.estudianteId),
    );

    return Scaffold(
      appBar: AppBar(title: Text('Tareas · ${hijo.nombres}')),
      body: periodosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            Center(child: Text('No se pudieron cargar los trimestres: $e')),
        data: (periodos) {
          if (periodos.isEmpty) {
            return const Center(
              child: Text('Todavía no hay trimestres configurados.'),
            );
          }
          if (periodoSeleccionado == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref
                  .read(
                    periodoSeleccionadoHijoProvider(hijo.estudianteId).notifier,
                  )
                  .state = periodos
                  .first
                  .id;
            });
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: periodos.map((p) {
                      final activo = p.id == periodoSeleccionado;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(p.nombre),
                          selected: activo,
                          selectedColor: marca.withValues(
                            alpha: isDark ? 0.28 : 0.15,
                          ),
                          side: BorderSide(
                            color: activo
                                ? marca
                                : Theme.of(context).dividerColor,
                          ),
                          labelStyle: TextStyle(
                            color: activo ? marca : null,
                            fontWeight: activo
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                          onSelected: (_) =>
                              ref
                                      .read(
                                        periodoSeleccionadoHijoProvider(
                                          hijo.estudianteId,
                                        ).notifier,
                                      )
                                      .state =
                                  p.id,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: periodoSeleccionado == null
                    ? const SizedBox.shrink()
                    : _TareasDelHijo(
                        matriculaId: hijo.matriculaId!,
                        periodoEvaluacionId: periodoSeleccionado,
                        estudianteId: hijo.estudianteId,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TareasDelHijo extends ConsumerWidget {
  const _TareasDelHijo({
    required this.matriculaId,
    required this.periodoEvaluacionId,
    required this.estudianteId,
  });

  final int matriculaId;
  final int periodoEvaluacionId;
  final int estudianteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tareasAsync = ref.watch(
      tareasHijoProvider((matriculaId, periodoEvaluacionId)),
    );

    return tareasAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar las tareas: $e')),
      data: (resp) => _ListaTareas(
        resp: resp,
        estudianteId: estudianteId,
        matriculaId: matriculaId,
        periodoEvaluacionId: periodoEvaluacionId,
      ),
    );
  }
}

class _ListaTareas extends ConsumerWidget {
  const _ListaTareas({
    required this.resp,
    required this.estudianteId,
    required this.matriculaId,
    required this.periodoEvaluacionId,
  });

  final TareasHijoResponse resp;
  final int estudianteId;
  final int matriculaId;
  final int periodoEvaluacionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtros = ref.watch(filtrosTareasHijoProvider(estudianteId));
    final notifier = ref.read(filtrosTareasHijoProvider(estudianteId).notifier);

    final materias = {for (final t in resp.tareas) t.materiaNombre}.toList()
      ..sort();

    var lista = resp.tareas;
    if (filtros.estado != null) {
      lista = lista.where((t) => t.estadoCalculado == filtros.estado).toList();
    }
    if (filtros.materia != null) {
      lista = lista.where((t) => t.materiaNombre == filtros.materia).toList();
    }
    if (filtros.busqueda.trim().isNotEmpty) {
      final b = filtros.busqueda.trim().toLowerCase();
      lista = lista
          .where(
            (t) =>
                t.evaluacionNombre.toLowerCase().contains(b) ||
                t.materiaNombre.toLowerCase().contains(b),
          )
          .toList();
    }

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(
        tareasHijoProvider((matriculaId, periodoEvaluacionId)),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _ResumenGrid(
            resumen: resp.resumen,
            filtroActivo: filtros.estado,
            onTap: (e) {
              notifier.state = filtros.estado == e
                  ? filtros.copyWith(limpiarEstado: true)
                  : filtros.copyWith(estado: e);
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) =>
                      notifier.state = filtros.copyWith(busqueda: v),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Buscar evaluación...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: filtros.busqueda.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () =>
                                notifier.state = filtros.copyWith(busqueda: ''),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              if (filtros.hayFiltros) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Limpiar filtros',
                  onPressed: () => notifier.state = FiltrosTareas.vacio,
                  icon: const Icon(
                    Icons.filter_alt_off_outlined,
                    color: Color(0xFFEF4444),
                  ),
                ),
              ],
            ],
          ),
          if (materias.length > 1) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MateriaChip(
                    label: 'Todas las materias',
                    activo: filtros.materia == null,
                    onTap: () =>
                        notifier.state = filtros.copyWith(limpiarMateria: true),
                  ),
                  for (final m in materias)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _MateriaChip(
                        label: m,
                        activo: filtros.materia == m,
                        onTap: () =>
                            notifier.state = filtros.copyWith(materia: m),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (lista.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    size: 48,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    filtros.hayFiltros
                        ? 'No hay tareas con estos filtros'
                        : 'No hay evaluaciones publicadas para este trimestre',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            ...lista.map((t) => _TarjetaTarea(tarea: t)),
        ],
      ),
    );
  }
}

class _MateriaChip extends StatelessWidget {
  const _MateriaChip({
    required this.label,
    required this.activo,
    required this.onTap,
  });
  final String label;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final marca = theme.colorScheme.primary;
    return ChoiceChip(
      label: Text(label),
      selected: activo,
      selectedColor: marca.withValues(
        alpha: theme.brightness == Brightness.dark ? 0.28 : 0.15,
      ),
      side: BorderSide(color: activo ? marca : theme.dividerColor),
      labelStyle: TextStyle(
        color: activo ? marca : null,
        fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _ResumenGrid extends StatelessWidget {
  const _ResumenGrid({
    required this.resumen,
    required this.filtroActivo,
    required this.onTap,
  });
  final ResumenTareas resumen;
  final EstadoTarea? filtroActivo;
  final void Function(EstadoTarea) onTap;

  @override
  Widget build(BuildContext context) {
    final stats = [
      (EstadoTarea.pendiente, resumen.pendientes),
      (EstadoTarea.atrasado, resumen.atrasados),
      (EstadoTarea.entregado, resumen.entregados),
      (EstadoTarea.ausente, resumen.ausentes),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.1,
      children: stats.map((s) {
        final (estado, valor) = s;
        final cfg = estadoTareaConfig[estado]!;
        final seleccionado = filtroActivo == estado;
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onTap(estado),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cfg.color.withValues(alpha: seleccionado ? 0.16 : 0.07),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: cfg.color.withValues(alpha: seleccionado ? 0.55 : 0.22),
                width: seleccionado ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$valor',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                    color: cfg.color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${cfg.label}${valor == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: cfg.color,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _TarjetaTarea extends StatefulWidget {
  const _TarjetaTarea({required this.tarea});
  final TareaHijo tarea;

  @override
  State<_TarjetaTarea> createState() => _TarjetaTareaState();
}

class _TarjetaTareaState extends State<_TarjetaTarea> {
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tarea;
    final cfg = estadoTareaConfig[t.estadoCalculado]!;
    final dimCfg = t.dimensionCodigo != null
        ? dimensionesConfig[t.dimensionCodigo]
        : null;
    final colorDias = colorDiasRestantes(t.diasRestantes, t.estadoCalculado);
    final hayDetalle =
        (t.descripcion?.isNotEmpty ?? false) ||
        (t.instrucciones?.isNotEmpty ?? false) ||
        (t.observacionDocente?.isNotEmpty ?? false) ||
        t.notaSobre100 != null;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cfg.color.withValues(alpha: _expandido ? 0.4 : 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: cfg.color.withValues(alpha: isDark ? 0.08 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: hayDetalle
                  ? () => setState(() => _expandido = !_expandido)
                  : null,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cfg.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        cfg.icono,
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              t.evaluacionNombre,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            _Badge(cfg.label, cfg.color),
                            if (t.tipo != null)
                              _Badge(
                                tiposEvaluacionLabels[t.tipo] ?? t.tipo!,
                                Colors.grey,
                                sutil: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          children: [
                            Text(
                              t.materiaNombre,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            if (dimCfg != null)
                              _Badge(dimCfg.label, Color(dimCfg.colorHex)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            if (t.fechaLimite != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.event, size: 13, color: colorDias),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${formatDiasRestantes(t.diasRestantes)} (${_formatFechaCortaLocal(t.fechaLimite)})',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: colorDias,
                                    ),
                                  ),
                                ],
                              ),
                            if (t.notaSobre100 != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: cfg.color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${t.notaSobre100}/100',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    color: cfg.color,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.open_in_new,
                          size: 16,
                          color: cfg.color,
                        ),
                        onPressed: () => _abrirDetalle(context, t),
                      ),
                      if (hayDetalle)
                        Icon(
                          _expandido ? Icons.expand_less : Icons.expand_more,
                          size: 20,
                          color: Colors.grey.shade500,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (_expandido) ...[
              const Divider(height: 20),
              if (t.descripcion?.isNotEmpty ?? false) ...[
                _MiniLabel('Descripción'),
                Text(
                  t.descripcion!,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 10),
              ],
              if (t.instrucciones?.isNotEmpty ?? false) ...[
                _MiniLabel('Instrucciones'),
                Text(
                  t.instrucciones!,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 10),
              ],
              if (t.observacionDocente?.isNotEmpty ?? false) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OBSERVACIÓN DEL DOCENTE',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF3B82F6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '"${t.observacionDocente}"',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String _formatFechaCortaLocal(String? f) => _formatFechaCorta(f) ?? '';

  void _abrirDetalle(BuildContext context, TareaHijo tarea) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => DetalleTareaScreen(tarea: tarea)));
  }
}

class _MiniLabel extends StatelessWidget {
  const _MiniLabel(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        texto.toUpperCase(),
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: Colors.grey.shade500,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.color, {this.sutil = false});
  final String label;
  final Color color;
  final bool sutil;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: sutil
            ? color.withValues(alpha: 0.08)
            : color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: sutil ? Colors.grey.shade600 : color,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// DETALLE COMPLETO — adjuntos + rúbrica
// ─────────────────────────────────────────────────────────────

/// Pantalla de detalle de una evaluación puntual, equivalente al Drawer
/// DetalleEvaluacion.tsx de la web: carga en paralelo el detalle completo
/// (adjuntos foto/PDF) y la rúbrica, y muestra nota + observación.
class DetalleTareaScreen extends ConsumerWidget {
  const DetalleTareaScreen({super.key, required this.tarea});
  final TareaHijo tarea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cfg = estadoTareaConfig[tarea.estadoCalculado]!;
    final dimCfg = tarea.dimensionCodigo != null
        ? dimensionesConfig[tarea.dimensionCodigo]
        : null;
    final detalleAsync = ref.watch(
      detalleEvaluacionProvider(tarea.evaluacionId),
    );

    return Scaffold(
      appBar: AppBar(title: Text(tarea.evaluacionNombre)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Text(
                tarea.materiaNombre,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              if (dimCfg != null) ...[
                const SizedBox(width: 8),
                _Badge(dimCfg.label, Color(dimCfg.colorHex)),
              ],
              const Spacer(),
              _Badge(cfg.label, cfg.color),
            ],
          ),
          const SizedBox(height: 16),

          detalleAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => const SizedBox.shrink(),
            data: (detalle) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if ((detalle.descripcion?.isNotEmpty ?? false) ||
                    (detalle.instrucciones?.isNotEmpty ?? false)) ...[
                  if (detalle.descripcion?.isNotEmpty ?? false) ...[
                    _MiniLabel('Descripción'),
                    Text(
                      detalle.descripcion!,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (detalle.instrucciones?.isNotEmpty ?? false) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'INSTRUCCIONES DEL DOCENTE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF3B82F6),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            detalle.instrucciones!,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],

                if (detalle.fotoUrl != null || detalle.pdfUrl != null) ...[
                  _MiniLabel('Archivos adjuntos'),
                  if (detalle.fotoUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        detalle.fotoUrl!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (detalle.pdfUrl != null)
                    OutlinedButton.icon(
                      onPressed:
                          () {}, // el link_preview/webview de apertura de PDF ya lo maneja tu app en otros módulos
                      icon: const Icon(
                        Icons.picture_as_pdf_outlined,
                        color: Color(0xFFEF4444),
                      ),
                      label: Text(
                        detalle.pdfNombre ?? 'Abrir PDF de instrucciones',
                      ),
                    ),
                  const SizedBox(height: 16),
                ],

                if (detalle.rubrica.isNotEmpty) ...[
                  _MiniLabel('Rúbrica de evaluación'),
                  _TablaRubrica(
                    criterios: detalle.rubrica,
                    puntajeMax: tarea.puntajeMaximo,
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),

          if (tarea.notaSobre100 != null ||
              (tarea.observacionDocente?.isNotEmpty ?? false)) ...[
            _MiniLabel('Resultado'),
            if (tarea.notaSobre100 != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: cfg.color,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      '${tarea.notaSobre100}',
                      style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const Text(
                      'sobre 100 puntos',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${tarea.puntajeObtenido ?? '—'} / ${tarea.puntajeMaximo} pts',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            if (tarea.observacionDocente?.isNotEmpty ?? false)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'OBSERVACIÓN DEL DOCENTE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF3B82F6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '"${tarea.observacionDocente}"',
                      style: const TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
          ],

          _MiniLabel('Datos de la evaluación'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.6,
            children: [
              _DatoCard('Puntaje máximo', '${tarea.puntajeMaximo} pts'),
              _DatoCard('Peso en dimensión', '×${tarea.pesoEnDimension}'),
              _DatoCard('Período', tarea.periodoNombre),
              _DatoCard(
                'Publicado el',
                _formatFechaCorta(tarea.publicadoEn) ?? '—',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DatoCard extends StatelessWidget {
  const _DatoCard(this.label, this.valor);
  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _TablaRubrica extends StatelessWidget {
  const _TablaRubrica({required this.criterios, required this.puntajeMax});
  final List<CriterioRubrica> criterios;
  final double puntajeMax;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ordenados = [...criterios]
      ..sort((a, b) => a.orden.compareTo(b.orden));

    return Column(
      children: ordenados.map((c) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.criterio,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    '${c.puntosPosibles} pts',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              if (c.descripcion?.isNotEmpty ?? false) ...[
                const SizedBox(height: 4),
                Text(
                  c.descripcion!,
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
              ],
              if ([
                c.nivelExcelente,
                c.nivelBueno,
                c.nivelBasico,
                c.nivelInsuficiente,
              ].any((n) => n?.isNotEmpty ?? false)) ...[
                const SizedBox(height: 8),
                if (c.nivelExcelente?.isNotEmpty ?? false)
                  _NivelRow(
                    'Excelente',
                    c.nivelExcelente!,
                    const Color(0xFF10B981),
                  ),
                if (c.nivelBueno?.isNotEmpty ?? false)
                  _NivelRow('Bueno', c.nivelBueno!, const Color(0xFF3B82F6)),
                if (c.nivelBasico?.isNotEmpty ?? false)
                  _NivelRow('Básico', c.nivelBasico!, const Color(0xFFF59E0B)),
                if (c.nivelInsuficiente?.isNotEmpty ?? false)
                  _NivelRow(
                    'Insuficiente',
                    c.nivelInsuficiente!,
                    const Color(0xFFEF4444),
                  ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _NivelRow extends StatelessWidget {
  const _NivelRow(this.nivel, this.texto, this.color);
  final String nivel;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 11, color: Colors.black87),
          children: [
            TextSpan(
              text: '$nivel: ',
              style: TextStyle(fontWeight: FontWeight.w800, color: color),
            ),
            TextSpan(
              text: texto,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }
}
