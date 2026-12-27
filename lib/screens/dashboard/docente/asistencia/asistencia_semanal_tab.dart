// screens/dashboard/docente/asistencia/asistencia_semanal_tab.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/asistencia_docente.dart';
import '../../../../providers/asistencia_docente_provider.dart';
import '../../../../services/asistencia_docente_service.dart';
import '../../../../utils/date_utils.dart';
import '../widgets/docente_module_ui.dart';

const _estadosSemanal = [
  (EstadoAsistencia.presente, Color(0xFF10B981), Icons.check_circle_rounded),
  (EstadoAsistencia.ausente, Color(0xFFEF4444), Icons.cancel_rounded),
  (EstadoAsistencia.tardanza, Color(0xFFF59E0B), Icons.access_time_rounded),
  (EstadoAsistencia.justificado, Color(0xFF3B82F6), Icons.verified_rounded),
  (
    EstadoAsistencia.faltaParcial,
    Color(0xFF8B5CF6),
    Icons.remove_circle_outline_rounded,
  ),
];

(EstadoAsistencia, Color, IconData) _cfgEstado(EstadoAsistencia estado) =>
    _estadosSemanal.firstWhere((c) => c.$1 == estado);

Color _colorPctSemanal(double p) => p >= 80
    ? const Color(0xFF10B981)
    : p >= 65
        ? const Color(0xFFF59E0B)
        : const Color(0xFFEF4444);

enum _FiltroSemanal { todos, criticos, perfectos }

class _DiaSemana {
  final String fecha;
  final DateTime date;
  final String nombreDia;
  final String nombreCorto;
  final int numeroDia;
  final String mesCorto;
  final bool esHoy;

  const _DiaSemana({
    required this.fecha,
    required this.date,
    required this.nombreDia,
    required this.nombreCorto,
    required this.numeroDia,
    required this.mesCorto,
    required this.esHoy,
  });
}

DateTime _parseFechaNoon(String? iso) {
  if (iso != null && iso.length >= 10) {
    final limpio = normalizarFechaIso(iso);
    final partes = limpio.split('-');
    if (partes.length == 3) {
      final y = int.tryParse(partes[0]);
      final m = int.tryParse(partes[1]);
      final d = int.tryParse(partes[2]);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d, 12);
      }
    }
  }
  final n = DateUtilsBolivia.now();
  return DateTime(n.year, n.month, n.day, 12);
}

String _isoFromDate(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final dia = d.day.toString().padLeft(2, '0');
  return '$y-$m-$dia';
}

List<_DiaSemana> _obtenerDiasSemana(DateTime refDate) {
  final diffToMonday = refDate.weekday - DateTime.monday;
  final lunes = DateTime(refDate.year, refDate.month, refDate.day - diffToMonday, 12);
  final hoyIso = DateUtilsBolivia.hoyIso();

  const nombres = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes'];
  const cortos = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie'];

  return List.generate(5, (i) {
    final dia = DateTime(lunes.year, lunes.month, lunes.day + i, 12);
    final fecha = _isoFromDate(dia);
    return _DiaSemana(
      fecha: fecha,
      date: dia,
      nombreDia: nombres[i],
      nombreCorto: cortos[i],
      numeroDia: dia.day,
      mesCorto: DateUtilsBolivia.mesesCorto[dia.month - 1],
      esHoy: fecha == hoyIso,
    );
  });
}

class AsistenciaSemanalTab extends ConsumerStatefulWidget {
  const AsistenciaSemanalTab({
    super.key,
    required this.asignacionId,
    required this.fechaInicial,
    required this.fechaActualPase,
    required this.onIrAPaseDia,
  });

  final int asignacionId;
  final String fechaInicial;
  final String fechaActualPase;
  final void Function(String fecha) onIrAPaseDia;

  @override
  ConsumerState<AsistenciaSemanalTab> createState() =>
      _AsistenciaSemanalTabState();
}

class _AsistenciaSemanalTabState extends ConsumerState<AsistenciaSemanalTab> {
  late DateTime _fechaReferencia;
  final _busquedaCtrl = TextEditingController();
  String _busqueda = '';
  _FiltroSemanal _filtro = _FiltroSemanal.todos;

  @override
  void initState() {
    super.initState();
    _fechaReferencia = _parseFechaNoon(widget.fechaInicial);
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  void _cambiarSemana(int deltaDias) {
    setState(() {
      _fechaReferencia = DateTime(
        _fechaReferencia.year,
        _fechaReferencia.month,
        _fechaReferencia.day + deltaDias,
        12,
      );
    });
  }

  void _irSemanaActual() {
    final n = DateUtilsBolivia.now();
    setState(() {
      _fechaReferencia = DateTime(n.year, n.month, n.day, 12);
    });
  }

  void _abrirEdicion({
    required EstudianteDia est,
    required _DiaSemana dia,
    required AsistenciaRegistro? registro,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditarAsistenciaSemanalSheet(
        asignacionId: widget.asignacionId,
        fechaActualPase: widget.fechaActualPase,
        estudiante: est,
        dia: dia,
        registro: registro,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final diasSemana = _obtenerDiasSemana(_fechaReferencia);
    final param = AsistenciaSemanalParam(
      asignacionId: widget.asignacionId,
      fechaInicio: diasSemana.first.fecha,
      fechaFin: diasSemana.last.fecha,
    );
    final semanalAsync = ref.watch(asistenciaSemanalProvider(param));
    final dIni = diasSemana.first;
    final dFin = diasSemana.last;
    final labelRango =
        '${dIni.numeroDia} ${dIni.mesCorto} — ${dFin.numeroDia} ${dFin.mesCorto}, ${dFin.date.year}';

    return RefreshIndicator(
      color: p.accent,
      onRefresh: () async => ref.invalidate(asistenciaSemanalProvider(param)),
      child: semanalAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: p.accent),
        ),
        error: (e, _) => DocentePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No se pudo cargar la sábana semanal.\n$e',
          onRetry: () => ref.invalidate(asistenciaSemanalProvider(param)),
        ),
        data: (data) {
          if (data.estudiantes.isEmpty) {
            return const DocentePullToRefreshState(
              icon: Icons.groups_outlined,
              mensaje: 'Sin estudiantes registrados en esta materia.',
            );
          }

          int totalMarcados = 0;
          int presentes = 0;
          int ausentes = 0;
          int tardanzas = 0;
          int justificados = 0;
          final diasConClaseSet = <String>{};
          int perfectos = 0;
          int criticos = 0;

          final metricasPorMat = <int, ({int reg, int val, double pct})>{};

          for (final est in data.estudiantes) {
            final regEst = data.mapa[est.matriculaId] ?? const {};
            int regCount = 0;
            int valCount = 0;
            bool tieneFalta = false;

            for (final d in diasSemana) {
              final asis = regEst[d.fecha];
              if (asis != null) {
                totalMarcados++;
                regCount++;
                diasConClaseSet.add(d.fecha);
                switch (asis.estado) {
                  case EstadoAsistencia.presente:
                    presentes++;
                    valCount++;
                  case EstadoAsistencia.ausente:
                    ausentes++;
                    tieneFalta = true;
                  case EstadoAsistencia.tardanza:
                    tardanzas++;
                    valCount++;
                  case EstadoAsistencia.justificado:
                    justificados++;
                    valCount++;
                  case EstadoAsistencia.faltaParcial:
                    tieneFalta = true;
                }
              }
            }

            final pct = regCount > 0 ? (valCount / regCount) * 100 : 100.0;
            metricasPorMat[est.matriculaId] = (
              reg: regCount,
              val: valCount,
              pct: pct,
            );

            if (regCount > 0 && pct == 100 && !tieneFalta) perfectos++;
            if (regCount > 0 && pct < 70) criticos++;
          }

          final pctGlobal = totalMarcados > 0
              ? ((presentes + tardanzas + justificados) / totalMarcados) * 100
              : 0.0;
          final colorGlobal = _colorPctSemanal(pctGlobal);

          final query = _busqueda.trim().toLowerCase();
          final filtrados = data.estudiantes.where((est) {
            if (query.isNotEmpty) {
              final texto =
                  '${est.estudianteNombres} ${est.estudianteApellidos} ${est.estudianteCodigo}'
                      .toLowerCase();
              if (!texto.contains(query)) return false;
            }
            final m = metricasPorMat[est.matriculaId]!;
            if (_filtro == _FiltroSemanal.criticos) {
              return m.reg > 0 && m.pct < 70;
            }
            if (_filtro == _FiltroSemanal.perfectos) {
              return m.reg > 0 && m.pct == 100;
            }
            return true;
          }).toList();

          final diasPermitidosLower = data.diasPermitidos
              .map((d) => d.trim().toLowerCase())
              .toSet();

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // 1. Header y navegador de semanas
              DocenteSurfaceCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const DocenteIconBox(
                          icon: Icons.calendar_month_rounded,
                          size: 40,
                          iconSize: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sábana Semanal',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: p.titleColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$labelRango · ${data.estudiantes.length} estudiantes',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colorGlobal.withValues(
                              alpha: p.isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colorGlobal.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${pctGlobal.round()}%',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: colorGlobal,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                'Semana',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.isDark
                            ? Colors.white.withValues(alpha: 0.04)
                            : p.accent.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: p.isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : p.accent.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => _cambiarSemana(-7),
                            tooltip: 'Semana anterior',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.chevron_left_rounded,
                              color: p.titleColor,
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: TextButton.icon(
                                onPressed: _irSemanaActual,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: Icon(
                                  Icons.today_rounded,
                                  size: 16,
                                  color: accentText,
                                ),
                                label: Text(
                                  'Hoy',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: accentText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _cambiarSemana(7),
                            tooltip: 'Semana siguiente',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.chevron_right_rounded,
                              color: p.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (data.diasPermitidos.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: accentText,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Días con clase: ${data.diasPermitidos.join(', ')}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.subtitleColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // 2. KPI Grid (3x2)
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.55,
                children: [
                  _KpiSemanalCard(
                    label: 'Días con clase',
                    valor: '${diasConClaseSet.length}/5',
                    color: const Color(0xFF8B5CF6),
                  ),
                  _KpiSemanalCard(
                    label: 'Presentes',
                    valor: '$presentes',
                    color: const Color(0xFF10B981),
                  ),
                  _KpiSemanalCard(
                    label: 'Ausentes',
                    valor: '$ausentes',
                    color: const Color(0xFFEF4444),
                  ),
                  _KpiSemanalCard(
                    label: 'Tardanzas',
                    valor: '$tardanzas',
                    color: const Color(0xFFF59E0B),
                  ),
                  _KpiSemanalCard(
                    label: 'Justificados',
                    valor: '$justificados',
                    color: const Color(0xFF3B82F6),
                  ),
                  _KpiSemanalCard(
                    label: 'Críticos <70%',
                    valor: '$criticos',
                    color: const Color(0xFFEF4444),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 3. Buscador y filtros
              DocenteSearchField(
                controller: _busquedaCtrl,
                hintText: 'Buscar estudiante...',
                onChanged: (v) => setState(() => _busqueda = v),
                onClear: () => setState(() => _busqueda = ''),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    PadreFilterPill(
                      label: 'Todos (${data.estudiantes.length})',
                      icon: Icons.groups_rounded,
                      selected: _filtro == _FiltroSemanal.todos,
                      onTap: () =>
                          setState(() => _filtro = _FiltroSemanal.todos),
                    ),
                    const SizedBox(width: 8),
                    PadreFilterPill(
                      label: 'Críticos ($criticos)',
                      icon: Icons.warning_amber_rounded,
                      selected: _filtro == _FiltroSemanal.criticos,
                      onTap: () =>
                          setState(() => _filtro = _FiltroSemanal.criticos),
                    ),
                    const SizedBox(width: 8),
                    PadreFilterPill(
                      label: '100% ($perfectos)',
                      icon: Icons.verified_rounded,
                      selected: _filtro == _FiltroSemanal.perfectos,
                      onTap: () =>
                          setState(() => _filtro = _FiltroSemanal.perfectos),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 4. Acceso rápido a pase de lista por día
              DocenteSurfaceCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.edit_calendar_rounded,
                          size: 14,
                          color: accentText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Toca un día para ir al pase de lista',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.subtitleColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (int i = 0; i < diasSemana.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: _DiaQuickTile(
                              dia: diasSemana[i],
                              tieneClase: diasPermitidosLower.contains(
                                diasSemana[i].nombreDia.toLowerCase(),
                              ),
                              onTap: () =>
                                  widget.onIrAPaseDia(diasSemana[i].fecha),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // 5. Tarjetas semanales por estudiante
              if (filtrados.isEmpty)
                DocenteSurfaceCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 36,
                        color: p.subtitleColor,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No se encontraron estudiantes para los filtros seleccionados',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.subtitleColor,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (int i = 0; i < filtrados.length; i++)
                  _EstudianteSemanalCard(
                    numero: i + 1,
                    est: filtrados[i],
                    diasSemana: diasSemana,
                    registrosPorFecha:
                        data.mapa[filtrados[i].matriculaId] ?? const {},
                    diasRegistrados: metricasPorMat[filtrados[i].matriculaId]!.reg,
                    porcentaje: metricasPorMat[filtrados[i].matriculaId]!.pct,
                    onTapCelda: (dia, registro) => _abrirEdicion(
                      est: filtrados[i],
                      dia: dia,
                      registro: registro,
                    ),
                  ),

              const SizedBox(height: 6),

              // 6. Leyenda
              DocenteSurfaceCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Leyenda:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: p.subtitleColor,
                          ),
                        ),
                        for (final cfg in _estadosSemanal)
                          _LeyendaItem(
                            sigla: cfg.$1.labelCorto,
                            label: cfg.$1.label,
                            color: cfg.$2,
                          ),
                        _LeyendaItem(
                          sigla: '—',
                          label: 'Sin marcar',
                          color: p.subtitleColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Toca cualquier celda para registrar o corregir asistencia',
                      style: TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w600,
                        color: p.subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KpiSemanalCard extends StatelessWidget {
  const _KpiSemanalCard({
    required this.label,
    required this.valor,
    required this.color,
  });

  final String label;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: p.isDark ? 0.28 : 0.20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            valor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: color,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: p.subtitleColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiaQuickTile extends StatelessWidget {
  const _DiaQuickTile({
    required this.dia,
    required this.tieneClase,
    required this.onTap,
  });

  final _DiaSemana dia;
  final bool tieneClase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return Material(
      color: dia.esHoy
          ? p.accent.withValues(alpha: p.isDark ? 0.20 : 0.13)
          : (p.isDark
              ? Colors.white.withValues(alpha: 0.04)
              : p.accent.withValues(alpha: 0.04)),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: dia.esHoy
                  ? p.accent.withValues(alpha: 0.55)
                  : (p.isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : p.accent.withValues(alpha: 0.12)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dia.nombreCorto,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: dia.esHoy ? accentText : p.subtitleColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${dia.numeroDia}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: dia.esHoy ? accentText : p.titleColor,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tieneClase
                      ? (dia.esHoy ? p.accent : const Color(0xFF10B981))
                      : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EstudianteSemanalCard extends StatelessWidget {
  const _EstudianteSemanalCard({
    required this.numero,
    required this.est,
    required this.diasSemana,
    required this.registrosPorFecha,
    required this.diasRegistrados,
    required this.porcentaje,
    required this.onTapCelda,
  });

  final int numero;
  final EstudianteDia est;
  final List<_DiaSemana> diasSemana;
  final Map<String, AsistenciaRegistro> registrosPorFecha;
  final int diasRegistrados;
  final double porcentaje;
  final void Function(_DiaSemana dia, AsistenciaRegistro? registro) onTapCelda;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorPctSemanal(porcentaje);
    final esCritico = diasRegistrados > 0 && porcentaje < 70;

    return DocenteSurfaceCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      highlighted: esCritico,
      accentOverride: esCritico ? const Color(0xFFEF4444) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 20,
                child: Text(
                  '$numero',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.subtitleColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              CircleAvatar(
                radius: 17,
                backgroundColor: color.withValues(alpha: 0.78),
                child: Text(
                  est.iniciales,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            est.nombreCompleto,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: p.titleColor,
                            ),
                          ),
                        ),
                        if (esCritico) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 14,
                            color: Color(0xFFEF4444),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      est.estudianteCodigo.isNotEmpty
                          ? est.estudianteCodigo
                          : 'Mat: #${est.matriculaId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: p.subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 56,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      diasRegistrados > 0 ? '${porcentaje.round()}%' : '—',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: diasRegistrados > 0 ? color : p.subtitleColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: diasRegistrados > 0 ? porcentaje / 100 : 0,
                        minHeight: 5,
                        backgroundColor: p.isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.06),
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (int i = 0; i < diasSemana.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _CeldaDiaWidget(
                    dia: diasSemana[i],
                    registro: registrosPorFecha[diasSemana[i].fecha],
                    onTap: () => onTapCelda(
                      diasSemana[i],
                      registrosPorFecha[diasSemana[i].fecha],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CeldaDiaWidget extends StatelessWidget {
  const _CeldaDiaWidget({
    required this.dia,
    required this.registro,
    required this.onTap,
  });

  final _DiaSemana dia;
  final AsistenciaRegistro? registro;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = registro != null ? _cfgEstado(registro!.estado).$2 : null;
    final tieneNota = registro != null &&
        ((registro!.observaciones?.trim().isNotEmpty ?? false) ||
            registro!.solicitudPermisoId != null);

    return Material(
      color: color != null
          ? color.withValues(alpha: p.isDark ? 0.18 : 0.11)
          : (p.isDark
              ? Colors.white.withValues(alpha: 0.03)
              : Colors.black.withValues(alpha: 0.025)),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: color != null
                      ? color.withValues(alpha: 0.45)
                      : (p.isDark
                          ? Colors.white.withValues(alpha: 0.09)
                          : Colors.black.withValues(alpha: 0.08)),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    dia.nombreCorto,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: p.subtitleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    registro != null ? registro!.estado.labelCorto : '—',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: color ?? p.subtitleColor,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
            if (tieneNota)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color ?? p.accent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LeyendaItem extends StatelessWidget {
  const _LeyendaItem({
    required this.sigla,
    required this.label,
    required this.color,
  });

  final String sigla;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: p.isDark ? 0.18 : 0.12),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Text(
            sigla,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: p.subtitleColor,
          ),
        ),
      ],
    );
  }
}

class _EditarAsistenciaSemanalSheet extends ConsumerStatefulWidget {
  const _EditarAsistenciaSemanalSheet({
    required this.asignacionId,
    required this.fechaActualPase,
    required this.estudiante,
    required this.dia,
    required this.registro,
  });

  final int asignacionId;
  final String fechaActualPase;
  final EstudianteDia estudiante;
  final _DiaSemana dia;
  final AsistenciaRegistro? registro;

  @override
  ConsumerState<_EditarAsistenciaSemanalSheet> createState() =>
      _EditarAsistenciaSemanalSheetState();
}

class _EditarAsistenciaSemanalSheetState
    extends ConsumerState<_EditarAsistenciaSemanalSheet> {
  late EstadoAsistencia _estado;
  late final TextEditingController _obsCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _estado = widget.registro?.estado ?? EstadoAsistencia.presente;
    _obsCtrl = TextEditingController(text: widget.registro?.observaciones ?? '');
  }

  @override
  void dispose() {
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final obs = _obsCtrl.text.trim();
    final registro = widget.registro;

    setState(() => _saving = true);
    try {
      if (registro != null && registro.id > 0) {
        await AsistenciaDocenteService.corregir(
          id: registro.id,
          estado: _estado,
          observaciones: obs.isEmpty ? null : obs,
        );
      } else {
        await AsistenciaDocenteService.registrarIndividual(
          matriculaId: widget.estudiante.matriculaId,
          asignacionDocenteId: widget.asignacionId,
          fecha: widget.dia.fecha,
          estado: _estado,
          observaciones: obs.isEmpty ? null : obs,
        );
      }

      ref.invalidate(asistenciaSemanalProvider);
      ref.invalidate(reporteClaseProvider(widget.asignacionId));
      ref.invalidate(misAsignacionesProvider(widget.dia.fecha));
      if (widget.dia.fecha == widget.fechaActualPase) {
        ref
            .read(listaDiaProvider.notifier)
            .cargar(widget.asignacionId, widget.fechaActualPase);
      }

      if (mounted) navigator.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Asistencia actualizada correctamente'),
        ),
      );
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? e.response?.data['message']?.toString()
          : null;
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg ?? 'No se pudo guardar la asistencia.'),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo guardar: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final esEdicion = widget.registro != null && widget.registro!.id > 0;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      margin: EdgeInsets.only(bottom: bottomInset),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border.all(
          color: p.accent.withValues(alpha: p.isDark ? 0.22 : 0.14),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.subtitleColor.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        esEdicion
                            ? 'Corregir Asistencia'
                            : 'Registrar Asistencia',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: p.titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.dia.nombreDia} ${widget.dia.numeroDia} de ${widget.dia.mesCorto}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: p.subtitleColor),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : p.accent.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: p.isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : p.accent.withValues(alpha: 0.14),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: p.accent.withValues(alpha: 0.22),
                    child: Text(
                      widget.estudiante.iniciales,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: p.isDark ? p.accent : p.accentDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.estudiante.nombreCompleto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: p.titleColor,
                          ),
                        ),
                        Text(
                          [
                            if (widget.estudiante.estudianteCodigo.isNotEmpty)
                              widget.estudiante.estudianteCodigo,
                            if (widget.registro != null &&
                                widget.registro!.horaMarcacion.isNotEmpty)
                              'Marcado ${widget.registro!.horaMarcacion}',
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 11,
                            color: p.subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'SELECCIONAR ESTADO',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: p.subtitleColor,
              ),
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 8) / 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _estadosSemanal.map((cfg) {
                    final selected = _estado == cfg.$1;
                    return SizedBox(
                      width: width,
                      child: Material(
                        color: selected
                            ? cfg.$2.withValues(alpha: p.isDark ? 0.20 : 0.13)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: _saving
                              ? null
                              : () => setState(() => _estado = cfg.$1),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? cfg.$2
                                    : (p.isDark
                                        ? Colors.white.withValues(alpha: 0.12)
                                        : Colors.black.withValues(alpha: 0.12)),
                                width: selected ? 1.6 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  cfg.$3,
                                  size: 17,
                                  color: selected ? cfg.$2 : p.subtitleColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    cfg.$1.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: selected ? cfg.$2 : p.titleColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _obsCtrl,
              maxLines: 2,
              enabled: !_saving,
              style: TextStyle(color: p.titleColor, fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Observaciones (opcional)',
                hintText: 'Ej: Justificativo médico entregado...',
                labelStyle: TextStyle(color: p.subtitleColor, fontSize: 12.5),
                hintStyle: TextStyle(
                  color: p.subtitleColor.withValues(alpha: 0.65),
                  fontSize: 12.5,
                ),
                filled: true,
                fillColor: p.isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.black.withValues(alpha: 0.025),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: p.isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : Colors.black.withValues(alpha: 0.10),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: p.isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : Colors.black.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(
                        color: p.subtitleColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'Cancelar',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.titleColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _guardar,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.isDark ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _saving
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.isDark ? Colors.black : Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 18),
                    label: Text(
                      _saving ? 'Guardando...' : 'Guardar',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
