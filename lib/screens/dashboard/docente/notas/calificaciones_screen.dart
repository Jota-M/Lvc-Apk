// screens/dashboard/docente/notas/calificaciones_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';

class CalificacionesScreen extends ConsumerStatefulWidget {
  const CalificacionesScreen({super.key, required this.evaluacion});
  final Evaluacion evaluacion;

  @override
  ConsumerState<CalificacionesScreen> createState() => _CalificacionesScreenState();
}

class _CalificacionesScreenState extends ConsumerState<CalificacionesScreen> {
  final _busquedaCtrl = TextEditingController();
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        ref.read(calificacionesProvider.notifier).cargar(widget.evaluacion.id, widget.evaluacion.puntajeMaximo));
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(calificacionesProvider);
    final notifier = ref.read(calificacionesProvider.notifier);
    final theme = Theme.of(context);

    final listaFiltrada = _busqueda.trim().isEmpty
        ? state.lista
        : state.lista
        .where((e) => '${e.estudianteNombres} ${e.estudianteApellidos} ${e.estudianteCodigo}'
        .toLowerCase()
        .contains(_busqueda.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.evaluacion.nombre, overflow: TextOverflow.ellipsis)),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null && state.lista.isEmpty
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(state.error!)))
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Puntaje máximo: ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts · ${state.editados} de ${state.lista.length} con nota',
                          style: TextStyle(fontSize: 11.5, color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _busquedaCtrl,
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Buscar estudiante...',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                  onChanged: (v) => setState(() => _busqueda = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: listaFiltrada.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final est = listaFiltrada[i];
                final edicion = state.ediciones[est.matriculaId];
                return _FilaCalificacion(
                  numero: i + 1,
                  est: est,
                  puntajeMaximo: widget.evaluacion.puntajeMaximo,
                  puntajeActual: edicion?.puntajeObtenido ?? est.puntajeObtenido,
                  ausente: edicion?.estaAusente ?? est.estaAusente,
                  onCambiarPuntaje: (v) => notifier.editarNota(est.matriculaId, puntaje: v),
                  onCambiarAusente: (v) => notifier.editarNota(est.matriculaId, ausente: v),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${state.editados} de ${state.lista.length} con nota',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.grey),
                  ),
                ),
                FilledButton.icon(
                  onPressed: state.isSaving || state.editados == 0
                      ? null
                      : () async {
                    final ok = await notifier.guardar(widget.evaluacion.id);
                    if (ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Notas guardadas correctamente')),
                      );
                    } else if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ref.read(calificacionesProvider).error ?? 'Error al guardar')),
                      );
                    }
                  },
                  icon: state.isSaving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(state.isSaving ? 'Guardando...' : 'Guardar (${state.editados})'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaCalificacion extends StatefulWidget {
  const _FilaCalificacion({
    required this.numero,
    required this.est,
    required this.puntajeMaximo,
    required this.puntajeActual,
    required this.ausente,
    required this.onCambiarPuntaje,
    required this.onCambiarAusente,
  });

  final int numero;
  final CalificacionEstudiante est;
  final double puntajeMaximo;
  final double? puntajeActual;
  final bool ausente;
  final void Function(double) onCambiarPuntaje;
  final void Function(bool) onCambiarAusente;

  @override
  State<_FilaCalificacion> createState() => _FilaCalificacionState();
}

class _FilaCalificacionState extends State<_FilaCalificacion> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.puntajeActual?.toStringAsFixed(1) ?? '');
  }

  @override
  void didUpdateWidget(covariant _FilaCalificacion oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Si el ausente se marcó desde otro lado (o el estado se recarga), reflejamos el valor
    final nuevoTexto = widget.ausente ? '' : (widget.puntajeActual?.toStringAsFixed(1) ?? '');
    if (!_ctrl.selection.isValid && _ctrl.text != nuevoTexto) {
      _ctrl.text = nuevoTexto;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color get _colorEstado {
    if (widget.ausente) return const Color(0xFFEF4444);
    if (widget.puntajeActual == null) return Colors.grey;
    final pct = widget.puntajeActual! / widget.puntajeMaximo;
    if (pct >= 0.51) return const Color(0xFF10B981);
    return const Color(0xFFF59E0B);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorEstado;
    final tieneNota = widget.ausente || widget.puntajeActual != null;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tieneNota ? color.withValues(alpha: 0.35) : theme.dividerColor.withValues(alpha: 0.18)),
        color: tieneNota ? color.withValues(alpha: 0.06) : null,
      ),
      child: Row(
        children: [
          SizedBox(width: 20, child: Text('${widget.numero}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.grey))),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 16,
            backgroundColor: tieneNota ? color.withValues(alpha: 0.7) : Colors.grey.withValues(alpha: 0.5),
            child: Text(widget.est.iniciales, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.est.nombreCompleto,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                Text(widget.est.estudianteCodigo, style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 64,
            child: TextField(
              controller: _ctrl,
              enabled: !widget.ausente,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                hintText: '—',
                filled: true,
              ),
              onChanged: (v) {
                final parsed = double.tryParse(v.replaceAll(',', '.'));
                if (parsed != null) {
                  final clamped = parsed.clamp(0, widget.puntajeMaximo).toDouble();
                  widget.onCambiarPuntaje(clamped);
                }
              },
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: 'Ausente',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => widget.onCambiarAusente(!widget.ausente),
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: widget.ausente ? const Color(0xFFEF4444).withValues(alpha: 0.15) : theme.dividerColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.person_off_outlined, size: 16, color: widget.ausente ? const Color(0xFFEF4444) : Colors.grey),
              ),
            ),
          ),
        ],
      ),
    );
  }
}