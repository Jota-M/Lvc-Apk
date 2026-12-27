// lib/screens/dashboard/docente/pdc/pdc_nuevo_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/pdc.dart';
import '../../../../providers/pdc_provider.dart';
import '../../../../services/pdc_service.dart';
import '../widgets/docente_module_ui.dart';
import 'pdc_detalle_screen.dart';

class _AdaptacionRowCtrls {
  final TextEditingController estudiante;
  final TextEditingController dificultad;
  String nivel = 'Nivel 1 Básico';

  _AdaptacionRowCtrls({
    required String estudianteInicial,
  })  : estudiante = TextEditingController(text: estudianteInicial),
        dificultad = TextEditingController();

  void dispose() {
    estudiante.dispose();
    dificultad.dispose();
  }
}

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Formulario de creación y generación de un PDC nuevo con IA.
class PdcNuevoScreen extends ConsumerStatefulWidget {
  const PdcNuevoScreen({super.key});

  @override
  ConsumerState<PdcNuevoScreen> createState() => _PdcNuevoScreenState();
}

class _PdcNuevoScreenState extends ConsumerState<PdcNuevoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _numeroCtrl = TextEditingController(text: '1');
  final _contenidosCtrl = TextEditingController();
  final _promptCtrl = TextEditingController();

  PdcOpcionDocente? _opcion;
  int _trimestre = 1;
  DateTime _fechaInicio = DateTime.now();
  DateTime _fechaFin = DateTime.now().add(const Duration(days: 28));
  int _semanas = 4;
  bool _adaptacionesGenerales = true;
  bool _adaptacionesSignificativas = false;
  final List<_AdaptacionRowCtrls> _adaptacionesRows = [
    _AdaptacionRowCtrls(estudianteInicial: 'Estudiante 1'),
  ];
  bool _generando = false;

  @override
  void dispose() {
    _numeroCtrl.dispose();
    _contenidosCtrl.dispose();
    _promptCtrl.dispose();
    for (final r in _adaptacionesRows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarSiguienteNumero() async {
    final op = _opcion;
    if (op == null) return;
    try {
      final n = await PdcService.siguienteNumero(
        periodoAcademicoId: op.periodoAcademicoId,
        gradoMateriaId: op.gradoMateriaId,
        trimestre: _trimestre,
      );
      if (mounted) {
        _numeroCtrl.text = '$n';
      }
    } catch (_) {
      // Mantiene el número actual si falla el sugerido.
    }
  }

  Future<void> _pickFecha({required bool esInicio}) async {
    final base = esInicio ? _fechaInicio : _fechaFin;
    final elegida = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 2),
      locale: const Locale('es', 'BO'),
    );
    if (elegida != null) {
      setState(() {
        if (esInicio) {
          _fechaInicio = elegida;
          if (_fechaFin.isBefore(_fechaInicio)) {
            _fechaFin = _fechaInicio.add(Duration(days: _semanas * 7));
          }
        } else {
          _fechaFin = elegida;
        }
      });
    }
  }

  Future<void> _generar() async {
    if (_opcion == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un curso y materia')),
      );
      return;
    }
    if (_fechaFin.isBefore(_fechaInicio)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La fecha de fin no puede ser menor a la de inicio'),
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _generando = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 18),
                Text(
                  'Generando PDC con IA...',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                SizedBox(height: 6),
                Text(
                  'Esto puede tardar unos segundos. No cierres esta pantalla.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final estudiantesAdapt = _adaptacionesSignificativas
          ? _adaptacionesRows
              .map(
                (r) => PdcEstudianteAdaptacion(
                  estudiante: r.estudiante.text.trim().isEmpty
                      ? 'Estudiante'
                      : r.estudiante.text.trim(),
                  dificultad: r.dificultad.text.trim(),
                  nivel: r.nivel,
                ),
              )
              .where((e) => e.dificultad.length >= 2)
              .toList()
          : const <PdcEstudianteAdaptacion>[];

      final pdc = await PdcService.crear(
        CrearPdcPayload(
          numero: int.tryParse(_numeroCtrl.text.trim()) ?? 1,
          trimestre: _trimestre,
          periodoAcademicoId: _opcion!.periodoAcademicoId,
          gradoMateriaId: _opcion!.gradoMateriaId,
          fechaInicio: _isoDate(_fechaInicio),
          fechaFin: _isoDate(_fechaFin),
          semanas: _semanas,
          contenidos: _contenidosCtrl.text.trim(),
          promptAdicional: _promptCtrl.text.trim(),
          adaptacionesGenerales: _adaptacionesGenerales,
          adaptacionesSignificativas: _adaptacionesSignificativas,
          estudiantesAdaptaciones: estudiantesAdapt,
        ),
      );

      ref.invalidate(pdcCuotaProvider);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // cerrar loading dialog
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => PdcDetalleScreen(pdcId: pdc.id)),
      );
    } on DioException catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        final msg = e.response?.data?['message']?.toString() ??
            'Error al generar el PDC';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar el PDC: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final opcionesAsync = ref.watch(pdcOpcionesProvider);
    final cuotaAsync = ref.watch(pdcCuotaProvider);
    final cuotaAgotada =
        cuotaAsync.valueOrNull != null && cuotaAsync.valueOrNull!.restantes <= 0;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Nuevo PDC con IA',
                subtitulo: 'Generación curricular asistida',
                trailingIcon: Icons.auto_awesome_rounded,
              ),
              Expanded(
                child: opcionesAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => SelectorHijosStateCard(
                    icon: Icons.cloud_off_rounded,
                    mensaje: 'No se pudieron cargar tus asignaciones.\n$e',
                    onRetry: () => ref.invalidate(pdcOpcionesProvider),
                  ),
                  data: (opciones) {
                    if (opciones.isEmpty) {
                      return const SelectorHijosStateCard(
                        icon: Icons.school_outlined,
                        mensaje:
                            'No tienes cursos asignados para generar un PDC.',
                      );
                    }

                    if (_opcion == null) {
                      _opcion = opciones.first;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _cargarSiguienteNumero();
                      });
                    }

                    return Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                        children: [
                          if (cuotaAgotada)
                            DocenteSurfaceCard(
                              highlighted: true,
                              accentOverride: const Color(0xFFDC2626),
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: Color(0xFFDC2626),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Alcanzaste tu cuota de generaciones IA. Reinicia el ${cuotaAsync.valueOrNull!.reiniciaEl}.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: p.titleColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Curso y materia + Trimestre + Número
                          DocenteSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '1. Datos del curso',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: p.titleColor,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  initialValue: _opcion?.key,
                                  isExpanded: true,
                                  dropdownColor: p.cardBg,
                                  decoration: InputDecoration(
                                    labelText: 'Curso y materia *',
                                    filled: true,
                                    fillColor: p.bgColor,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  items: opciones
                                      .map(
                                        (o) => DropdownMenuItem<String>(
                                          value: o.key,
                                          child: Text(
                                            '${o.gradoNombre} · ${o.materiaNombre} (${o.nivelNombre})',
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: p.titleColor,
                                              fontSize: 13.2,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (key) {
                                    if (key == null) return;
                                    PdcOpcionDocente? found;
                                    for (final o in opciones) {
                                      if (o.key == key) {
                                        found = o;
                                        break;
                                      }
                                    }
                                    if (found != null) {
                                      setState(() => _opcion = found);
                                      _cargarSiguienteNumero();
                                    }
                                  },
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Trimestre',
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w700,
                                    color: p.subtitleColor,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  children: [1, 2, 3]
                                      .map(
                                        (t) => PadreFilterPill(
                                          label: 'Trimestre $t',
                                          selected: _trimestre == t,
                                          onTap: () {
                                            setState(() => _trimestre = t);
                                            _cargarSiguienteNumero();
                                          },
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _numeroCtrl,
                                        keyboardType: TextInputType.number,
                                        style: TextStyle(color: p.titleColor),
                                        decoration: InputDecoration(
                                          labelText: 'PDC N.º',
                                          filled: true,
                                          fillColor: p.bgColor,
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: DropdownButtonFormField<int>(
                                        initialValue: _semanas,
                                        dropdownColor: p.cardBg,
                                        decoration: InputDecoration(
                                          labelText: 'Semanas',
                                          filled: true,
                                          fillColor: p.bgColor,
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        items: List.generate(
                                          12,
                                          (i) => DropdownMenuItem(
                                            value: i + 1,
                                            child: Text(
                                              '${i + 1} sem.',
                                              style: TextStyle(
                                                color: p.titleColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                        onChanged: (v) {
                                          if (v != null) {
                                            setState(() {
                                              _semanas = v;
                                              _fechaFin = _fechaInicio.add(
                                                Duration(days: v * 7),
                                              );
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _DateButton(
                                        label: 'Inicio',
                                        value: _isoDate(_fechaInicio),
                                        onTap: () =>
                                            _pickFecha(esInicio: true),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _DateButton(
                                        label: 'Fin',
                                        value: _isoDate(_fechaFin),
                                        onTap: () =>
                                            _pickFecha(esInicio: false),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Contenidos y prompt
                          DocenteSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '2. Contenidos a desarrollar',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: p.titleColor,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _contenidosCtrl,
                                  minLines: 4,
                                  maxLines: 7,
                                  style: TextStyle(
                                    color: p.titleColor,
                                    fontSize: 13.5,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Contenidos curriculares *',
                                    hintText:
                                        'Ej: Fracciones equivalentes, suma y resta de fracciones homogéneas...',
                                    filled: true,
                                    fillColor: p.bgColor,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().length < 3) {
                                      return 'Ingresa los contenidos (mín. 3 caracteres)';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _promptCtrl,
                                  minLines: 2,
                                  maxLines: 4,
                                  style: TextStyle(
                                    color: p.titleColor,
                                    fontSize: 13.2,
                                  ),
                                  decoration: InputDecoration(
                                    labelText:
                                        'Instrucciones adicionales (opcional)',
                                    hintText:
                                        'Ej: Enfocar actividades lúdicas y ejemplos cotidianos...',
                                    filled: true,
                                    fillColor: p.bgColor,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Adaptaciones
                          DocenteSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '3. Adaptaciones curriculares',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: p.titleColor,
                                  ),
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: p.accent,
                                  value: _adaptacionesGenerales,
                                  onChanged: (v) => setState(
                                    () => _adaptacionesGenerales = v,
                                  ),
                                  title: Text(
                                    'Adaptaciones generales',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.titleColor,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Sugerencias de inclusión para todo el curso.',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      color: p.subtitleColor,
                                    ),
                                  ),
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: p.accent,
                                  value: _adaptacionesSignificativas,
                                  onChanged: (v) => setState(
                                    () => _adaptacionesSignificativas = v,
                                  ),
                                  title: Text(
                                    'Adaptaciones significativas',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.titleColor,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Casos puntuales de estudiantes con necesidades específicas.',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      color: p.subtitleColor,
                                    ),
                                  ),
                                ),
                                if (_adaptacionesSignificativas) ...[
                                  const SizedBox(height: 8),
                                  for (var i = 0;
                                      i < _adaptacionesRows.length;
                                      i++)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: p.bgColor,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: p.accent
                                                .withValues(alpha: 0.2),
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: TextField(
                                                    controller:
                                                        _adaptacionesRows[i]
                                                            .estudiante,
                                                    style: TextStyle(
                                                      color: p.titleColor,
                                                      fontSize: 13,
                                                    ),
                                                    decoration:
                                                        const InputDecoration(
                                                      isDense: true,
                                                      labelText: 'Estudiante',
                                                    ),
                                                  ),
                                                ),
                                                if (_adaptacionesRows.length >
                                                    1)
                                                  IconButton(
                                                    icon: const Icon(
                                                      Icons
                                                          .delete_outline_rounded,
                                                      color: Color(0xFFDC2626),
                                                      size: 20,
                                                    ),
                                                    onPressed: () {
                                                      setState(() {
                                                        final r =
                                                            _adaptacionesRows
                                                                .removeAt(i);
                                                        r.dispose();
                                                      });
                                                    },
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            TextField(
                                              controller: _adaptacionesRows[i]
                                                  .dificultad,
                                              style: TextStyle(
                                                color: p.titleColor,
                                                fontSize: 13,
                                              ),
                                              decoration:
                                                  const InputDecoration(
                                                isDense: true,
                                                labelText:
                                                    'Dificultad / Necesidad',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: accentText,
                                    ),
                                    onPressed: () => setState(() {
                                      _adaptacionesRows.add(
                                        _AdaptacionRowCtrls(
                                          estudianteInicial:
                                              'Estudiante ${_adaptacionesRows.length + 1}',
                                        ),
                                      );
                                    }),
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('Agregar estudiante'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Botón generar
                          SizedBox(
                            height: 52,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.accent,
                                foregroundColor:
                                    p.isDark ? Colors.black : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed:
                                  (_generando || cuotaAgotada) ? null : _generar,
                              icon: const Icon(Icons.auto_awesome_rounded),
                              label: const Text(
                                'Generar PDC con IA',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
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

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: p.bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: p.subtitleColor.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 15, color: accentText),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 10.5, color: p.subtitleColor),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: p.titleColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
