import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../models/padre_asistencia.dart';
import '../../../providers/padre_asistencia_provider.dart';

/// Formulario de solicitud de permiso para un hijo.
/// En lugar de pedir horas manuales tediosas, consulta las materias del día
/// según el horario escolar publicado para que el padre elija fácilmente
/// si falta todo el día o a cuáles materias no asistirá.
class SolicitarPermisoScreen extends ConsumerStatefulWidget {
  const SolicitarPermisoScreen({
    super.key,
    required this.hijo,
    this.materiasDisponibles = const [],
  });

  final Hijo hijo;

  /// Fallback opcional de (asignacionDocenteId, materiaNombre) cuando el curso
  /// aún no tiene horario publicado.
  final List<(int, String)> materiasDisponibles;

  @override
  ConsumerState<SolicitarPermisoScreen> createState() =>
      _SolicitarPermisoScreenState();
}

class _SolicitarPermisoScreenState
    extends ConsumerState<SolicitarPermisoScreen> {
  late DateTime _fecha;
  String? _motivo;
  bool _esDiaCompleto = true;
  final Set<int> _materiasSeleccionadas = <int>{};
  final _descripcionCtrl = TextEditingController();
  File? _archivo;
  String? _errorMotivo;
  String? _errorMaterias;

  @override
  void initState() {
    super.initState();
    final hoy = DateTime.now();
    // Si hoy es domingo, pre-seleccionamos lunes para mostrar clases directo.
    _fecha = hoy.weekday == DateTime.sunday
        ? DateTime(hoy.year, hoy.month, hoy.day + 1)
        : DateTime(hoy.year, hoy.month, hoy.day);
  }

  @override
  void dispose() {
    _descripcionCtrl.dispose();
    super.dispose();
  }

  String _fmtIso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmtDisplay(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(hoy.year, hoy.month, hoy.day),
      lastDate: DateTime(hoy.year + 1),
    );
    if (elegida != null) {
      setState(() {
        _fecha = DateTime(elegida.year, elegida.month, elegida.day);
        _materiasSeleccionadas.clear();
        _errorMaterias = null;
      });
    }
  }

  Future<void> _adjuntarArchivo() async {
    final resultado = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    final path = resultado?.path;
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

  List<MateriaDiaHijo> _resolverMaterias(MateriasDiaResponse? resp) {
    if (resp != null && resp.materias.isNotEmpty) {
      return resp.materias;
    }
    if (resp != null && resp.sinClases) {
      return const [];
    }
    // Fallback si el curso no tiene horario publicado
    if (resp != null && !resp.tieneHorarioPublicado) {
      return widget.materiasDisponibles
          .map(
            (m) => MateriaDiaHijo(
              asignacionDocenteId: m.$1,
              materiaNombre: m.$2,
            ),
          )
          .toList();
    }
    return const [];
  }

  Future<void> _enviar(
    MateriasDiaResponse? resp,
    List<MateriaDiaHijo> materiasDia,
  ) async {
    final sinClases = resp?.sinClases ?? false;
    if (sinClases) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay clases programadas para la fecha elegida'),
        ),
      );
      return;
    }

    setState(() {
      _errorMotivo = _motivo == null ? 'Seleccioná el motivo' : null;
      _errorMaterias =
          !_esDiaCompleto && _materiasSeleccionadas.isEmpty
              ? 'Seleccioná al menos una materia'
              : null;
    });
    if (_errorMotivo != null || _errorMaterias != null) return;

    final seleccionValidada = _materiasSeleccionadas
        .where((id) => materiasDia.any((m) => m.asignacionDocenteId == id))
        .toList();

    final todasMarcadas = !_esDiaCompleto &&
        materiasDia.isNotEmpty &&
        seleccionValidada.length == materiasDia.length;

    final enviarDiaCompleto = _esDiaCompleto || todasMarcadas;

    String? horaInicio;
    String? horaFin;
    if (!enviarDiaCompleto && seleccionValidada.isNotEmpty) {
      final elegidas = materiasDia
          .where((m) => seleccionValidada.contains(m.asignacionDocenteId))
          .toList();
      final inicios = elegidas
          .map((m) => m.horaInicio)
          .whereType<String>()
          .where((h) => h.isNotEmpty)
          .toList()
        ..sort();
      final fines = elegidas
          .map((m) => m.horaFin)
          .whereType<String>()
          .where((h) => h.isNotEmpty)
          .toList()
        ..sort();
      if (inicios.isNotEmpty) horaInicio = inicios.first;
      if (fines.isNotEmpty) horaFin = fines.last;
    }

    final dto = CrearPermisoDTO(
      estudianteId: widget.hijo.estudianteId,
      asignacionDocenteId: null,
      asignacionDocenteIds:
          enviarDiaCompleto ? null : seleccionValidada,
      fechaAusencia: _fmtIso(_fecha),
      esDiaCompleto: enviarDiaCompleto,
      horaInicio: horaInicio,
      horaFin: horaFin,
      motivo: _motivo!,
      descripcion: _descripcionCtrl.text.trim().isEmpty
          ? null
          : _descripcionCtrl.text.trim(),
    );

    final ok = await ref.read(permisoActionsProvider.notifier).crear(
      dto,
      archivo: _archivo,
      estudianteId: widget.hijo.estudianteId,
    );

    if (!mounted) return;
    if (ok) {
      final total = enviarDiaCompleto ? 1 : seleccionValidada.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            total > 1
                ? 'Se enviaron $total solicitudes de permiso correctamente'
                : 'Solicitud de permiso enviada correctamente',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      final msg = ref.read(permisoActionsProvider.notifier).ultimoError ??
          'No se pudo enviar la solicitud. Probá de nuevo.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final enviando = ref.watch(permisoActionsProvider);
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final fechaIso = _fmtIso(_fecha);
    final materiasAsync = ref.watch(
      materiasDiaHijoProvider(
        (estudianteId: widget.hijo.estudianteId, fecha: fechaIso),
      ),
    );
    final resp = materiasAsync.valueOrNull;
    final materiasDia = _resolverMaterias(resp);
    final sinClases = resp?.sinClases ?? false;
    final seleccionCount = _materiasSeleccionadas
        .where((id) => materiasDia.any((m) => m.asignacionDocenteId == id))
        .length;
    final todasMarcadas = !_esDiaCompleto &&
        materiasDia.isNotEmpty &&
        seleccionCount == materiasDia.length;

    return Scaffold(
      appBar: AppBar(title: Text('Solicitar permiso · ${widget.hijo.nombres}')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Fecha
            const _CampoLabel('Fecha de ausencia'),
            OutlinedButton.icon(
              onPressed: _elegirFecha,
              icon: const Icon(Icons.event_outlined),
              label: Text(
                resp != null && resp.diaSemanaNombre.isNotEmpty
                    ? '${resp.diaSemanaNombre} ${_fmtDisplay(_fecha)}'
                    : _fmtDisplay(_fecha),
              ),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.all(14),
              ),
            ),

            if (materiasAsync.isLoading) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Consultando horario del día...',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ),
                ],
              ),
            ] else if (sinClases) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: Color(0xFFD97706),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        resp?.mensaje ??
                            'No hay clases programadas para este día según el horario escolar.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD97706),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),

            // Motivo
            const _CampoLabel('Motivo de la ausencia'),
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
                  selectedColor: primary.withValues(alpha: 0.18),
                  side: BorderSide(color: activo ? primary : theme.dividerColor),
                  labelStyle: TextStyle(
                    fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
                  ),
                );
              }).toList(),
            ),
            if (_errorMotivo != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _errorMotivo!,
                  style: const TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 12,
                  ),
                ),
              ),
            const SizedBox(height: 18),

            // Día completo / Selección por materias
            Material(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.03),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.4),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _esDiaCompleto,
                  onChanged: (v) => setState(() {
                    _esDiaCompleto = v;
                    _errorMaterias = null;
                  }),
                  title: const Text(
                    'Día completo',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    _esDiaCompleto
                        ? 'Ausencia en todas las materias del día'
                        : 'Elegí a qué materias no asistirá',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),

            if (_esDiaCompleto && materiasDia.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: materiasDia
                    .map(
                      (m) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          m.rangoHorario != null
                              ? '${m.materiaNombre} · ${m.rangoHorario}'
                              : m.materiaNombre,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: primary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],

            if (!_esDiaCompleto && !sinClases) ...[
              const SizedBox(height: 14),
              const _CampoLabel('¿A qué materias no asistirá?'),
              if (materiasAsync.hasError)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'No se pudo cargar el horario del día. Intentá cambiar la fecha.',
                    style: TextStyle(fontSize: 12, color: Colors.red.shade400),
                  ),
                )
              else if (materiasDia.isEmpty && !materiasAsync.isLoading)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'No hay materias disponibles para elegir en esta fecha.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                )
              else ...[
                for (final m in materiasDia)
                  _MateriaCheckCard(
                    materia: m,
                    seleccionada: _materiasSeleccionadas.contains(
                      m.asignacionDocenteId,
                    ),
                    onTap: () {
                      setState(() {
                        if (_materiasSeleccionadas.contains(
                          m.asignacionDocenteId,
                        )) {
                          _materiasSeleccionadas.remove(m.asignacionDocenteId);
                        } else {
                          _materiasSeleccionadas.add(m.asignacionDocenteId);
                        }
                        _errorMaterias = null;
                      });
                    },
                  ),
                if (todasMarcadas)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Marcaste todas las materias — se enviará como permiso de día completo.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                  ),
              ],
              if (_errorMaterias != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _errorMaterias!,
                    style: const TextStyle(
                      color: Color(0xFFDC2626),
                      fontSize: 12,
                    ),
                  ),
                ),
            ],

            const SizedBox(height: 18),
            const _CampoLabel('Descripción (opcional)'),
            TextField(
              controller: _descripcionCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText:
                    'Agregá detalles adicionales sobre el motivo de la ausencia...',
              ),
            ),

            const SizedBox(height: 18),
            const _CampoLabel('Documento de respaldo (opcional · máx. 5 MB)'),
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
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.attach_file,
                      color: Color(0xFF10B981),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _archivo!.path.split(Platform.pathSeparator).last,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: Color(0xFFEF4444),
                      ),
                      onPressed: () => setState(() => _archivo = null),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'Formatos aceptados: PDF, JPG, PNG',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),

            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: enviando || sinClases
                  ? null
                  : () => _enviar(resp, materiasDia),
              icon: enviando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(
                enviando
                    ? 'Enviando...'
                    : (!_esDiaCompleto &&
                            !todasMarcadas &&
                            seleccionCount > 1)
                        ? 'Enviar solicitud ($seleccionCount materias)'
                        : 'Enviar solicitud',
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MateriaCheckCard extends StatelessWidget {
  const _MateriaCheckCard({
    required this.materia,
    required this.seleccionada,
    required this.onTap,
  });

  final MateriaDiaHijo materia;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final horario = materia.rangoHorario;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: seleccionada
                ? primary.withValues(alpha: 0.1)
                : theme.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: seleccionada
                  ? primary
                  : theme.dividerColor.withValues(alpha: 0.35),
              width: seleccionada ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                seleccionada
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                color: seleccionada ? primary : Colors.grey.shade500,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      materia.materiaNombre,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: seleccionada ? primary : null,
                      ),
                    ),
                    if (horario != null || materia.docenteNombre != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        [
                          ?horario,
                          if (materia.docenteNombre != null)
                            materia.docenteNombre!,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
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

class _CampoLabel extends StatelessWidget {
  const _CampoLabel(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }
}
