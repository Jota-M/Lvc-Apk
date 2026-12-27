// lib/screens/dashboard/docente/materiales/subir_material_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../models/notas_docente.dart';
import '../../../../models/materiales_docente.dart';
import '../../../../models/temario_docente.dart';
import '../../../../providers/materiales_docente_provider.dart';
import '../../../../services/materiales_docente_service.dart';
import '../../../../services/temario_docente_service.dart';
import '../widgets/docente_module_ui.dart';

class SubirMaterialScreen extends ConsumerStatefulWidget {
  const SubirMaterialScreen({
    super.key,
    required this.materia,
  });

  final MateriaDocenteNotas materia;

  @override
  ConsumerState<SubirMaterialScreen> createState() => _SubirMaterialScreenState();
}

class _SubirMaterialScreenState extends ConsumerState<SubirMaterialScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _esEnlaceExterno = false;
  String? _archivoPath;
  String? _nombreArchivo;
  int? _tamanoArchivo;

  final _tituloCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();

  int? _tipoMaterialIdSeleccionado;
  final Set<int> _temasSeleccionados = {};

  bool _visibleParaEstudiantes = true;
  bool _esDestacado = false;
  bool _requiereDescarga = false;
  bool _subiendo = false;

  List<TemarioFila> _temario = [];
  bool _cargandoTemario = true;

  @override
  void initState() {
    super.initState();
    _cargarTemario();
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descripcionCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarTemario() async {
    try {
      final filas = await TemarioDocenteService.getTemario(
        gradoMateriaId: widget.materia.gradoMateriaId,
      );
      if (mounted) {
        setState(() {
          _temario = filas;
          _cargandoTemario = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _cargandoTemario = false);
    }
  }

  Future<void> _seleccionarArchivo() async {
    try {
      final f = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'ppt',
          'pptx',
          'xls',
          'xlsx',
          'jpg',
          'jpeg',
          'png',
          'mp4',
          'zip',
        ],
      );

      if (f != null) {
        final tamano = f.lengthSync() ?? await f.length();
        if (!mounted) return;
        setState(() {
          _archivoPath = f.path;
          _nombreArchivo = f.name;
          _tamanoArchivo = tamano;
          if (_tituloCtrl.text.trim().isEmpty) {
            // Sugerir nombre sin extensión como título
            final dot = f.name.lastIndexOf('.');
            _tituloCtrl.text = dot > 0 ? f.name.substring(0, dot) : f.name;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al seleccionar archivo: $e')),
        );
      }
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_esEnlaceExterno && (_archivoPath == null || _archivoPath!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes seleccionar un archivo para subir o cambiar a Enlace Web.'),
          backgroundColor: Colors.amber,
        ),
      );
      return;
    }

    if (_tipoMaterialIdSeleccionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona el tipo de material (PDF, Video, etc.).'),
          backgroundColor: Colors.amber,
        ),
      );
      return;
    }

    setState(() => _subiendo = true);

    try {
      final params = CrearMaterialParams(
        asignacionDocenteId: widget.materia.asignacionId,
        tipoMaterialId: _tipoMaterialIdSeleccionado!,
        titulo: _tituloCtrl.text.trim(),
        descripcion: _descripcionCtrl.text.trim().isNotEmpty ? _descripcionCtrl.text.trim() : null,
        esEnlaceExterno: _esEnlaceExterno,
        urlExterna: _esEnlaceExterno ? _urlCtrl.text.trim() : null,
        archivoPath: !_esEnlaceExterno ? _archivoPath : null,
        nombreArchivo: !_esEnlaceExterno ? _nombreArchivo : null,
        visibleParaEstudiantes: _visibleParaEstudiantes,
        esDestacado: _esDestacado,
        requiereDescarga: _requiereDescarga,
        fechaPublicacion: _visibleParaEstudiantes ? DateTime.now() : null,
        temasIds: _temasSeleccionados.toList(),
      );

      await MaterialesDocenteService.subirMaterial(params);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Material subido y publicado exitosamente'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar material: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  String _formatoBytes(int? b) {
    if (b == null) return '';
    if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(1)} KB';
    return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    const materialOrange = Color(0xFFF97316);

    final tiposAsync = ref.watch(tiposMaterialProvider);

    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Subir Nuevo Material',
                subtitulo:
                    '${widget.materia.materiaNombre} · ${widget.materia.gradoNombre} "${widget.materia.paraleloNombre}"',
                trailingIcon: Icons.upload_file_rounded,
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
                    children: [
                      // ── Selector de Modalidad (Archivo vs Enlace) ──────────
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: p.cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: p.accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(() => _esEnlaceExterno = false),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: !_esEnlaceExterno ? p.accent : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: !_esEnlaceExterno
                                        ? [
                                            BoxShadow(
                                              color: p.accent.withValues(alpha: 0.25),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.upload_file_rounded,
                                        size: 18,
                                        color: !_esEnlaceExterno
                                            ? (isDark ? Colors.black : Colors.white)
                                            : p.subtitleColor,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Archivo Físico',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: !_esEnlaceExterno
                                              ? (isDark ? Colors.black : Colors.white)
                                              : p.subtitleColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(() => _esEnlaceExterno = true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _esEnlaceExterno ? p.accent : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: _esEnlaceExterno
                                        ? [
                                            BoxShadow(
                                              color: p.accent.withValues(alpha: 0.25),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.link_rounded,
                                        size: 18,
                                        color: _esEnlaceExterno
                                            ? (isDark ? Colors.black : Colors.white)
                                            : p.subtitleColor,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Enlace Web (URL)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: _esEnlaceExterno
                                              ? (isDark ? Colors.black : Colors.white)
                                              : p.subtitleColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── Zona de Selección de Archivo o URL ─────────────────────────
            if (!_esEnlaceExterno) ...[
              if (_archivoPath == null)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _seleccionarArchivo,
                  child: Container(
                    height: 130,
                    decoration: BoxDecoration(
                      color: materialOrange.withValues(alpha: isDark ? 0.05 : 0.03),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: materialOrange.withValues(alpha: 0.4),
                        style: BorderStyle.solid,
                        width: 1.5,
                      ),
                    ),
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cloud_upload_outlined, size: 36, color: materialOrange),
                          SizedBox(height: 8),
                          Text('Toca para elegir archivo (PDF, Word, PPT, etc.)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          SizedBox(height: 3),
                          Text('Límite recomendado: hasta 15 MB',
                              style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: materialOrange.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: materialOrange.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: materialOrange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.insert_drive_file_rounded, color: materialOrange, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nombreArchivo ?? 'Archivo seleccionado',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatoBytes(_tamanoArchivo),
                              style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        tooltip: 'Cambiar archivo',
                        onPressed: _seleccionarArchivo,
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20, color: Colors.red),
                        tooltip: 'Quitar',
                        onPressed: () => setState(() {
                          _archivoPath = null;
                          _nombreArchivo = null;
                          _tamanoArchivo = null;
                        }),
                      ),
                    ],
                  ),
                ),
            ] else ...[
              TextFormField(
                controller: _urlCtrl,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'URL del Recurso Web *',
                  hintText: 'https://youtube.com/watch?v=... o Google Drive',
                  prefixIcon: const Icon(Icons.link_rounded),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Ingresa la URL del recurso';
                  final uri = Uri.tryParse(v.trim());
                  if (uri == null || !uri.hasScheme) return 'Ingresa una URL válida (ej. https://...)';
                  return null;
                },
              ),
            ],
            const SizedBox(height: 18),

            // ── Tipo de Material (Catálogo) ──────────────────────────────
            tiposAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Error al cargar tipos: $e', style: const TextStyle(color: Colors.red)),
              data: (tipos) {
                // Preseleccionar si no hay uno elegido
                if (_tipoMaterialIdSeleccionado == null && tipos.isNotEmpty) {
                  if (_esEnlaceExterno) {
                    final enlaceTipo = tipos.firstWhere(
                      (t) => t.nombre.toLowerCase().contains('enlace') || t.nombre.toLowerCase().contains('link'),
                      orElse: () => tipos.first,
                    );
                    _tipoMaterialIdSeleccionado = enlaceTipo.id;
                  } else {
                    _tipoMaterialIdSeleccionado = tipos.first.id;
                  }
                }

                return DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _tipoMaterialIdSeleccionado,
                  decoration: InputDecoration(
                    labelText: 'Tipo de Material *',
                    prefixIcon: const Icon(Icons.category_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: tipos.map((t) {
                    return DropdownMenuItem<int>(
                      value: t.id,
                      child: Text(t.nombre, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _tipoMaterialIdSeleccionado = val),
                  validator: (v) => v == null ? 'Selecciona el tipo de material' : null,
                );
              },
            ),
            const SizedBox(height: 16),

            // ── Título del Material ──────────────────────────────────────
            TextFormField(
              controller: _tituloCtrl,
              decoration: InputDecoration(
                labelText: 'Título del Material *',
                hintText: 'Ej. Guía de Estudio - Unidad 2',
                prefixIcon: const Icon(Icons.title_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa el título del material' : null,
            ),
            const SizedBox(height: 16),

            // ── Descripción / Consigna ────────────────────────────────────
            TextFormField(
              controller: _descripcionCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Descripción / Instrucciones (Opcional)',
                hintText: 'Explica a tus estudiantes qué contiene este material o cómo usarlo...',
                alignLabelWithHint: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),

            // ── Temas Vinculados del Temario ──────────────────────────────
            Text(
              'VINCULAR A TEMAS DEL CURSO',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),

            if (_cargandoTemario)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              )
            else if (_temario.isEmpty || _temario.every((f) => f.temaId == 0))
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Este curso aún no tiene temas registrados en el temario. El material se guardará como general del curso.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _temario.where((f) => f.temaId > 0).map((f) {
                  final sel = _temasSeleccionados.contains(f.temaId);
                  return FilterChip(
                    label: Text(
                      'T${f.temaNumero}: ${f.temaTitulo}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    selected: sel,
                    selectedColor: primary.withValues(alpha: 0.2),
                    checkmarkColor: primary,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _temasSeleccionados.add(f.temaId);
                        } else {
                          _temasSeleccionados.remove(f.temaId);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 20),

            // ── Opciones Adicionales (Switches) ───────────────────────────
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Visible para estudiantes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Si lo desactivas, quedará como borrador oculto', style: TextStyle(fontSize: 11.5)),
                    value: _visibleParaEstudiantes,
                    activeThumbColor: primary,
                    onChanged: (v) => setState(() => _visibleParaEstudiantes = v),
                  ),
                  Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.15)),
                  SwitchListTile(
                    title: const Text('Marcar como Destacado ⭐', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Aparecerá fijado en la parte superior para los alumnos', style: TextStyle(fontSize: 11.5)),
                    value: _esDestacado,
                    activeThumbColor: Colors.amber,
                    onChanged: (v) => setState(() => _esDestacado = v),
                  ),
                  if (!_esEnlaceExterno) ...[
                    Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.15)),
                    SwitchListTile(
                      title: const Text('Requiere Descarga', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      subtitle: const Text('Sugerir descarga en lugar de solo previsualización', style: TextStyle(fontSize: 11.5)),
                      value: _requiereDescarga,
                      activeThumbColor: primary,
                      onChanged: (v) => setState(() => _requiereDescarga = v),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),

            // ── Botón Guardar / Publicar ──────────────────────────────────
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: materialOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
                onPressed: _subiendo ? null : _guardar,
                icon: _subiendo
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.cloud_upload_rounded),
                label: Text(
                  _subiendo ? 'Subiendo material...' : 'Publicar Material',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
