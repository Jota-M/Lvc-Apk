// screens/dashboard/docente/notas/notas_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import 'materia_notas_detalle_screen.dart';
import '../tareas/docente_materia_tareas_inicial_screen.dart';
import 'centralizador_notas_screen.dart';

/// Agrupa las filas de mis-materias (una por trimestre) en una sola card
/// por materia+paralelo, para que el docente no vea 3 cards casi idénticas.
class _GrupoMateria {
  final String materiaNombre;
  final String gradoNombre;
  final String paraleloNombre;
  final String? materiaColor;
  final List<MateriaDocenteNotas> trimestres;

  _GrupoMateria({
    required this.materiaNombre,
    required this.gradoNombre,
    required this.paraleloNombre,
    required this.materiaColor,
    required this.trimestres,
  });

  bool get esInicial => trimestres.any(
    (m) =>
        m.modalidadEvaluacion == 'cualitativa' ||
        m.nivelNombre.toLowerCase().contains('inicial'),
  );

  String get nivelNombre =>
      trimestres.isNotEmpty ? trimestres.first.nivelNombre : '';

  /// Totales agregados de los 3 trimestres, para el resumen de la card.
  int get totalEstudiantes =>
      trimestres.isEmpty ? 0 : trimestres.first.totalEstudiantes;
  int get totalEvaluaciones =>
      trimestres.fold(0, (s, m) => s + m.totalEvaluaciones);
  int get totalNotas =>
      trimestres.fold(0, (s, m) => s + m.calificacionesRegistradas);
}

List<_GrupoMateria> _agrupar(List<MateriaDocenteNotas> materias) {
  final mapa = <String, _GrupoMateria>{};
  for (final m in materias) {
    final key = '${m.materiaNombre}|${m.gradoNombre}|${m.paraleloNombre}';
    mapa.putIfAbsent(
      key,
      () => _GrupoMateria(
        materiaNombre: m.materiaNombre,
        gradoNombre: m.gradoNombre,
        paraleloNombre: m.paraleloNombre,
        materiaColor: m.materiaColor,
        trimestres: [],
      ),
    );
    mapa[key]!.trimestres.add(m);
  }
  return mapa.values.toList();
}

class NotasScreen extends ConsumerWidget {
  const NotasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materiasAsync = ref.watch(misMateriasNotasProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0F172A)
          : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Calificaciones y Notas',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misMateriasNotasProvider),
        child: materiasAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(child: Text('No se pudo cargar tus materias: $e')),
            ],
          ),
          data: (materias) {
            if (materias.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  Center(
                    child: Text(
                      'No tenés materias asignadas para este período académico.',
                    ),
                  ),
                ],
              );
            }
            final grupos = _agrupar(materias);
            final totalEstudiantes = grupos.fold(
              0,
              (s, g) => s + g.totalEstudiantes,
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _HeaderBannerNotas(
                  totalCursos: grupos.length,
                  totalEstudiantes: totalEstudiantes,
                ),
                const SizedBox(height: 14),
                _CardCentralizadorInformes(materias: materias, grupos: grupos),
                const SizedBox(height: 16),
                ...grupos.map(
                  (grupo) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _MateriaCard(grupo: grupo),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeaderBannerNotas extends StatelessWidget {
  const _HeaderBannerNotas({
    required this.totalCursos,
    required this.totalEstudiantes,
  });

  final int totalCursos;
  final int totalEstudiantes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFFFACC15), Color(0xFFD97706)]
              : const [Color(0xFF0288D1), Color(0xFF01579B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1))
                .withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.black : Colors.white).withValues(
                    alpha: 0.16,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.fact_check_rounded,
                  color: isDark ? const Color(0xFF141414) : Colors.white,
                  size: 22,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.black : Colors.white).withValues(
                    alpha: 0.16,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (isDark ? Colors.black : Colors.white).withValues(
                      alpha: 0.25,
                    ),
                  ),
                ),
                child: Text(
                  '$totalCursos asignaturas',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isDark ? const Color(0xFF141414) : Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Planilla de Calificaciones',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: isDark ? const Color(0xFF141414) : Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Registra evaluaciones por dimensiones o listas de cotejo e informes cualitativos para $totalEstudiantes estudiantes.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: isDark
                  ? const Color(0xFF141414).withValues(alpha: 0.85)
                  : Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _MateriaCard extends StatelessWidget {
  const _MateriaCard({required this.grupo});
  final _GrupoMateria grupo;

  void _abrirSelectorTrimestre(BuildContext context) {
    if (grupo.esInicial) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DocenteMateriaTareasInicialScreen(
            materia: grupo.trimestres.first,
            trimestres: grupo.trimestres,
          ),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MateriaNotasDetalleScreen(
          materia: grupo.trimestres.first,
          trimestres: grupo.trimestres,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final esInicial = grupo.esInicial;

    final gradient = LinearGradient(
      colors: isDark
          ? const [Color(0xFFFACC15), Color(0xFFD97706)]
          : const [Color(0xFF0288D1), Color(0xFF01579B)],
    );

    final accentColor = isDark
        ? const Color(0xFFFACC15)
        : const Color(0xFF0288D1);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _abrirSelectorTrimestre(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: accentColor.withValues(alpha: isDark ? 0.35 : 0.25),
            width: esInicial ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: isDark ? 0.15 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    esInicial
                        ? Icons.child_care_rounded
                        : Icons.grading_rounded,
                    size: 22,
                    color: isDark ? const Color(0xFF141414) : Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              grupo.materiaNombre,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (esInicial)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                'Inicial · Cualitativa',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: accentColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${grupo.gradoNombre} "${grupo.paraleloNombre}"${grupo.nivelNombre.isNotEmpty ? ' · ${grupo.nivelNombre}' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right, color: accentColor),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MiniStat(
                  label: 'Estudiantes',
                  valor: grupo.totalEstudiantes,
                  color: const Color(0xFF3B82F6),
                ),
                _MiniStat(
                  label: esInicial ? 'Prácticas' : 'Evaluaciones',
                  valor: grupo.totalEvaluaciones,
                  color: accentColor,
                ),
                if (!esInicial)
                  _MiniStat(
                    label: 'Notas',
                    valor: grupo.totalNotas,
                    color: accentColor,
                  ),
                if (esInicial)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF16A34A).withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Cotejos / IA',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                        Text(
                          'Libreta Cualitativa',
                          style: TextStyle(fontSize: 9.5, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.calendar_view_month_outlined,
                  size: 14,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 6),
                Text(
                  grupo.trimestres.length == 1
                      ? grupo.trimestres.first.trimestreNombre ??
                            grupo.trimestres.first.periodoNombre
                      : (esInicial
                            ? 'Toca para abrir evaluación cualitativa'
                            : 'Toca para elegir el trimestre'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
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

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.valor,
    required this.color,
  });
  final String label;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$valor',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 9.5, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _CardCentralizadorInformes extends StatelessWidget {
  const _CardCentralizadorInformes({
    required this.materias,
    required this.grupos,
  });

  final List<MateriaDocenteNotas> materias;
  final List<_GrupoMateria> grupos;

  void _abrirCentralizador(BuildContext context) {
    if (grupos.isEmpty) return;

    if (grupos.length == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CentralizadorNotasScreen(
            materias: materias,
            materiaInicialSeleccionada: grupos.first.trimestres.first,
          ),
        ),
      );
      return;
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.table_chart_rounded, color: primary, size: 22),
                    const SizedBox(width: 8),
                    const Text(
                      'Centralizador por Curso',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Selecciona el curso o paralelo para centralizar informes y notas:',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: grupos.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final g = grupos[i];
                      return ListTile(
                        tileColor: isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF8FAFC),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: primary.withValues(alpha: 0.15),
                          child: Icon(
                            g.esInicial
                                ? Icons.child_care_rounded
                                : Icons.school_rounded,
                            color: primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          '${g.gradoNombre} "${g.paraleloNombre}"',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${g.materiaNombre} • ${g.nivelNombre}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CentralizadorNotasScreen(
                                materias: materias,
                                materiaInicialSeleccionada: g.trimestres.first,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1))
              .withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : Colors.grey.shade300).withValues(
              alpha: 0.25,
            ),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _abrirCentralizador(context),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.auto_stories_rounded,
                    color: primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'CENTRALIZADOR',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: primary,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Centralizar Informes y Calificaciones',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Visualiza la sábana general consolidada y el estado de informes cualitativos por curso.',
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.35,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: primary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
