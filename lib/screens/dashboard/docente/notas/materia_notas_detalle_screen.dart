// screens/dashboard/docente/notas/materia_notas_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import 'calificaciones_screen.dart';

class MateriaNotasDetalleScreen extends StatelessWidget {
  const MateriaNotasDetalleScreen({super.key, required this.materia});
  final MateriaDocenteNotas materia;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(materia.materiaNombre, overflow: TextOverflow.ellipsis),
          bottom: const TabBar(tabs: [
            Tab(text: 'Evaluaciones'),
            Tab(text: 'Nueva evaluación'),
          ]),
        ),
        body: TabBarView(
          children: [
            _EvaluacionesTab(materia: materia),
            _NuevaEvaluacionTab(materia: materia),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════ EVALUACIONES ═════════════════════════

class _EvaluacionesTab extends ConsumerWidget {
  const _EvaluacionesTab({required this.materia});
  final MateriaDocenteNotas materia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evaluacionesAsync = ref.watch(evaluacionesProvider(materia.asignacionId));
    final theme = Theme.of(context);

    return evaluacionesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Error: $e'))),
      data: (evaluaciones) {
        if (evaluaciones.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('Todavía no creaste evaluaciones para esta materia. Usá la pestaña "Nueva evaluación".',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            ),
          );
        }
        // Agrupamos por dimensión, mismo orden que la web: SER, SAB, HAC, AUT
        final grupos = <CodigoDimension, List<Evaluacion>>{};
        for (final ev in evaluaciones) {
          final dim = ev.dimensionCodigo ?? CodigoDimension.sab;
          grupos.putIfAbsent(dim, () => []).add(ev);
        }
        final orden = [CodigoDimension.ser, CodigoDimension.sab, CodigoDimension.hac, CodigoDimension.aut];

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(evaluacionesProvider(materia.asignacionId)),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final dim in orden)
                if (grupos[dim]?.isNotEmpty ?? false) ...[
                  _EncabezadoDimension(dim: dim),
                  const SizedBox(height: 8),
                  ...grupos[dim]!.map((ev) => _EvaluacionTile(ev: ev)),
                  const SizedBox(height: 16),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _EncabezadoDimension extends StatelessWidget {
  const _EncabezadoDimension({required this.dim});
  final CodigoDimension dim;

  @override
  Widget build(BuildContext context) {
    final cfg = dimensionesConfig[dim]!;
    final color = Color(cfg.colorHex);
    return Row(
      children: [
        Container(width: 4, height: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text('${cfg.label} (${cfg.porcentaje}%)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: color)),
      ],
    );
  }
}

class _EvaluacionTile extends StatelessWidget {
  const _EvaluacionTile({required this.ev});
  final Evaluacion ev;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dim = ev.dimensionCodigo ?? CodigoDimension.sab;
    final color = Color(dimensionesConfig[dim]!.colorHex);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CalificacionesScreen(evaluacion: ev)),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              if (ev.tipo != null) Text(ev.tipo!.label.split(' ').first, style: const TextStyle(fontSize: 18)),
              if (ev.tipo != null) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ev.nombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    Text(
                      '${ev.tipo != null ? ev.tipo!.label.split(' ').skip(1).join(' ') : 'Evaluación'} · Máx. ${ev.puntajeMaximo.toStringAsFixed(0)} pts${ev.fecha != null ? ' · ${ev.fecha}' : ''}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Ver notas', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════ NUEVA EVALUACIÓN ═════════════════════

class _NuevaEvaluacionTab extends ConsumerStatefulWidget {
  const _NuevaEvaluacionTab({required this.materia});
  final MateriaDocenteNotas materia;

  @override
  ConsumerState<_NuevaEvaluacionTab> createState() => _NuevaEvaluacionTabState();
}

class _NuevaEvaluacionTabState extends ConsumerState<_NuevaEvaluacionTab> {
  final _nombreCtrl = TextEditingController();
  final _puntajeCtrl = TextEditingController(text: '100');
  CodigoDimension _dimension = CodigoDimension.sab;
  TipoEvaluacion? _tipo;
  DateTime? _fecha;
  bool _visibleParaPadres = false;
  bool _guardando = false;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _puntajeCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (widget.materia.periodoEvaluacionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay un trimestre activo para registrar la evaluación.')),
      );
      return;
    }
    if (_nombreCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ingresá un nombre para la evaluación')));
      return;
    }
    final dimensiones = ref.read(dimensionesProvider).valueOrNull;
    final dimensionId = dimensiones?.firstWhere(
          (d) => d.codigo == _dimension,
      orElse: () => dimensiones.first,
    ).id;
    if (dimensionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo determinar la dimensión. Reintentá.')));
      return;
    }

    setState(() => _guardando = true);
    try {
      await NotasDocenteService.crearEvaluacion(
        asignacionDocenteId: widget.materia.asignacionId,
        dimensionEvaluacionId: dimensionId,
        periodoEvaluacionId: widget.materia.periodoEvaluacionId!,
        nombre: _nombreCtrl.text.trim(),
        tipo: _tipo,
        fecha: _fecha == null
            ? null
            : '${_fecha!.year.toString().padLeft(4, '0')}-${_fecha!.month.toString().padLeft(2, '0')}-${_fecha!.day.toString().padLeft(2, '0')}',
        puntajeMaximo: double.tryParse(_puntajeCtrl.text) ?? 100,
        visibleParaPadres: _visibleParaPadres,
      );
      if (mounted) {
        ref.invalidate(evaluacionesProvider(widget.materia.asignacionId));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evaluación creada correctamente')));
        _nombreCtrl.clear();
        setState(() {
          _tipo = null;
          _fecha = null;
          _visibleParaPadres = false;
        });
        DefaultTabController.of(context).animateTo(0);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo crear: $e')));
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dimensionesAsync = ref.watch(dimensionesProvider);
    final tiposPermitidos = dimensionesConfig[_dimension]!.tiposPermitidos;
    if (_tipo != null && !tiposPermitidos.contains(_tipo)) {
      _tipo = null;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Dimensión', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: CodigoDimension.values.map((dim) {
              final cfg = dimensionesConfig[dim]!;
              final color = Color(cfg.colorHex);
              final selected = _dimension == dim;
              return ChoiceChip(
                label: Text('${cfg.label} (${cfg.porcentaje}%)'),
                selected: selected,
                onSelected: (_) => setState(() => _dimension = dim),
                selectedColor: color.withValues(alpha: 0.18),
                labelStyle: TextStyle(color: selected ? color : null, fontWeight: FontWeight.w700, fontSize: 11.5),
                side: BorderSide(color: selected ? color : Colors.grey.withValues(alpha: 0.3)),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nombreCtrl,
            decoration: const InputDecoration(labelText: 'Nombre de la evaluación', hintText: 'Ej. Examen Unidad 3'),
          ),
          const SizedBox(height: 12),
          if (tiposPermitidos.isNotEmpty) ...[
            const Text('Tipo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tiposPermitidos.map((t) {
                final selected = _tipo == t;
                return ChoiceChip(
                  label: Text(t.label, style: const TextStyle(fontSize: 11.5)),
                  selected: selected,
                  onSelected: (_) => setState(() => _tipo = t),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _puntajeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Puntaje máximo'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final elegida = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(DateTime.now().year - 1),
                      lastDate: DateTime(DateTime.now().year + 1),
                    );
                    if (elegida != null) setState(() => _fecha = elegida);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Fecha (opcional)'),
                    child: Text(
                      _fecha == null
                          ? '—'
                          : '${_fecha!.day.toString().padLeft(2, '0')}/${_fecha!.month.toString().padLeft(2, '0')}/${_fecha!.year}',
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Visible para padres y estudiantes', style: TextStyle(fontSize: 13)),
            value: _visibleParaPadres,
            onChanged: (v) => setState(() => _visibleParaPadres = v),
          ),
          const SizedBox(height: 12),
          if (dimensionesAsync.hasError)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('No se pudieron cargar las dimensiones. Revisá tu conexión.',
                  style: TextStyle(color: Colors.red, fontSize: 12)),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: (_guardando || !dimensionesAsync.hasValue) ? null : _guardar,
              icon: _guardando
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.add),
              label: Text(_guardando ? 'Creando...' : 'Crear evaluación'),
            ),
          ),
        ],
      ),
    );
  }
}