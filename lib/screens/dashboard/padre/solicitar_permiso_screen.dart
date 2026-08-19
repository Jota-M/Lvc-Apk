import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../models/padre_asistencia.dart';
import '../../../providers/padre_asistencia_provider.dart';

/// Formulario de solicitud de permiso para un hijo — mismos campos y
/// validaciones que SolicitarPermisoModal.tsx de la web (fecha, motivo,
/// día completo / horario parcial, materia afectada opcional, descripción
/// y adjunto opcional), adaptado a un flujo de una sola pantalla en vez
/// del wizard de 2 pasos, más natural en mobile.
class SolicitarPermisoScreen extends ConsumerStatefulWidget {
  const SolicitarPermisoScreen({
    super.key,
    required this.hijo,
    this.materiasDisponibles = const [],
  });

  final Hijo hijo;

  /// Lista de (asignacionDocenteId, materiaNombre) para el selector
  /// opcional de "materia afectada". Si viene vacía, el permiso se pide
  /// directamente para el día completo / todas las materias.
  final List<(int, String)> materiasDisponibles;

  @override
  ConsumerState<SolicitarPermisoScreen> createState() => _SolicitarPermisoScreenState();
}

class _SolicitarPermisoScreenState extends ConsumerState<SolicitarPermisoScreen> {
  final _formKey = GlobalKey<FormState>();

  DateTime? _fecha;
  String? _motivo;
  bool _esDiaCompleto = true;
  TimeOfDay? _horaInicio;
  TimeOfDay? _horaFin;
  int? _asignacionDocenteId;
  final _descripcionCtrl = TextEditingController();
  File? _archivo;
  String? _errorMotivo;
  String? _errorHorario;

  @override
  void dispose() {
    _descripcionCtrl.dispose();
    super.dispose();
  }

  String _fmtHora(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha ?? hoy,
      firstDate: DateTime(hoy.year, hoy.month, hoy.day),
      lastDate: DateTime(hoy.year + 1),
    );
    if (elegida != null) setState(() => _fecha = elegida);
  }

  Future<void> _elegirHora({required bool esInicio}) async {
    final elegida = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (elegida != null) {
      setState(() {
        if (esInicio) {
          _horaInicio = elegida;
        } else {
          _horaFin = elegida;
        }
      });
    }
  }

  Future<void> _adjuntarArchivo() async {
    final resultado = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    final path = resultado?.files.single.path;
    if (path == null) return;

    final archivo = File(path);
    final bytes = await archivo.length();

    if (bytes > 5 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El archivo no puede superar los 5 MB'),
          ),
        );
      }
      return;
    }

    setState(() => _archivo = archivo);
  }

  Future<void> _enviar() async {
    setState(() {
      _errorMotivo = _motivo == null ? 'Seleccioná el motivo' : null;
      _errorHorario =
      !_esDiaCompleto && (_horaInicio == null || _horaFin == null) ? 'Indicá hora de inicio y fin' : null;
    });
    if (_fecha == null || _errorMotivo != null || _errorHorario != null) {
      if (_fecha == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seleccioná la fecha de ausencia')),
        );
      }
      return;
    }

    final dto = CrearPermisoDTO(
      estudianteId: widget.hijo.estudianteId,
      asignacionDocenteId: _asignacionDocenteId,
      fechaAusencia:
      '${_fecha!.year.toString().padLeft(4, '0')}-${_fecha!.month.toString().padLeft(2, '0')}-${_fecha!.day.toString().padLeft(2, '0')}',
      esDiaCompleto: _esDiaCompleto,
      horaInicio: !_esDiaCompleto && _horaInicio != null ? _fmtHora(_horaInicio!) : null,
      horaFin: !_esDiaCompleto && _horaFin != null ? _fmtHora(_horaFin!) : null,
      motivo: _motivo!,
      descripcion: _descripcionCtrl.text.trim().isEmpty ? null : _descripcionCtrl.text.trim(),
    );

    final ok = await ref.read(permisoActionsProvider.notifier).crear(
      dto,
      archivo: _archivo,
      estudianteId: widget.hijo.estudianteId,
    );

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Solicitud de permiso enviada correctamente')),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo enviar la solicitud. Probá de nuevo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final enviando = ref.watch(permisoActionsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text('Solicitar permiso · ${widget.hijo.nombres}')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Fecha
            _CampoLabel('Fecha de ausencia'),
            OutlinedButton.icon(
              onPressed: _elegirFecha,
              icon: const Icon(Icons.event_outlined),
              label: Text(
                _fecha == null
                    ? 'Elegir fecha'
                    : '${_fecha!.day.toString().padLeft(2, '0')}/${_fecha!.month.toString().padLeft(2, '0')}/${_fecha!.year}',
              ),
              style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.all(14)),
            ),
            const SizedBox(height: 18),

            // Motivo
            _CampoLabel('Motivo de la ausencia'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MotivoPermiso.todos.map((m) {
                final activo = _motivo == m.value;
                return ChoiceChip(
                  label: Text('${m.icono} ${m.label}'),
                  selected: activo,
                  onSelected: (_) => setState(() {
                    _motivo = m.value;
                    _errorMotivo = null;
                  }),
                  selectedColor: theme.colorScheme.primary.withValues(alpha: 0.18),
                  side: BorderSide(color: activo ? theme.colorScheme.primary : theme.dividerColor),
                  labelStyle: TextStyle(fontWeight: activo ? FontWeight.w800 : FontWeight.w500),
                );
              }).toList(),
            ),
            if (_errorMotivo != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_errorMotivo!, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
              ),
            const SizedBox(height: 18),

            // Día completo / parcial
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _esDiaCompleto,
                onChanged: (v) => setState(() => _esDiaCompleto = v),
                title: const Text('Día completo', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  _esDiaCompleto ? 'Ausencia en todas las materias del día' : 'Solo en un horario específico',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            if (!_esDiaCompleto) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _elegirHora(esInicio: true),
                      icon: const Icon(Icons.schedule, size: 18),
                      label: Text(_horaInicio == null ? 'Hora inicio' : _fmtHora(_horaInicio!)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _elegirHora(esInicio: false),
                      icon: const Icon(Icons.schedule, size: 18),
                      label: Text(_horaFin == null ? 'Hora fin' : _fmtHora(_horaFin!)),
                    ),
                  ),
                ],
              ),
              if (_errorHorario != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(_errorHorario!, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
                ),
            ],

            // Materia afectada (opcional)
            if (widget.materiasDisponibles.isNotEmpty) ...[
              const SizedBox(height: 18),
              _CampoLabel('Materia afectada (opcional)'),
              DropdownButtonFormField<int?>(
                initialValue: _asignacionDocenteId,
                decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Todas las materias del día')),
                  for (final m in widget.materiasDisponibles) DropdownMenuItem(value: m.$1, child: Text(m.$2)),
                ],
                onChanged: (v) => setState(() => _asignacionDocenteId = v),
              ),
            ],

            const SizedBox(height: 18),
            _CampoLabel('Descripción (opcional)'),
            TextField(
              controller: _descripcionCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Agregá detalles adicionales sobre el motivo de la ausencia...',
              ),
            ),

            const SizedBox(height: 18),
            _CampoLabel('Documento de respaldo (opcional · máx. 5 MB)'),
            if (_archivo == null)
              OutlinedButton.icon(
                onPressed: _adjuntarArchivo,
                icon: const Icon(Icons.attach_file),
                label: const Text('Adjuntar certificado o documento'),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.attach_file, color: Color(0xFF10B981), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _archivo!.path.split(Platform.pathSeparator).last,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: Color(0xFFEF4444)),
                      onPressed: () => setState(() => _archivo = null),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Text('Formatos aceptados: PDF, JPG, PNG', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),

            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: enviando ? null : _enviar,
              icon: enviando
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
                  : const Icon(Icons.send_outlined),
              label: Text(enviando ? 'Enviando...' : 'Enviar solicitud'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampoLabel extends StatelessWidget {
  const _CampoLabel(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        texto,
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.grey.shade600),
      ),
    );
  }
}