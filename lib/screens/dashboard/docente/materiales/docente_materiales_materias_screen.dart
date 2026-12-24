// lib/screens/dashboard/docente/materiales/docente_materiales_materias_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import 'docente_materia_materiales_screen.dart';

class _CursoMateriaItem {
  final MateriaDocenteNotas materia;
  final List<MateriaDocenteNotas> trimestres;

  _CursoMateriaItem({
    required this.materia,
    required this.trimestres,
  });

  String get key => '${materia.materiaNombre}|${materia.gradoNombre}|${materia.paraleloNombre}';
}

List<_CursoMateriaItem> _agruparCursos(List<MateriaDocenteNotas> materias) {
  final mapa = <String, _CursoMateriaItem>{};
  for (final m in materias) {
    final k = '${m.materiaNombre}|${m.gradoNombre}|${m.paraleloNombre}';
    if (!mapa.containsKey(k)) {
      mapa[k] = _CursoMateriaItem(materia: m, trimestres: [m]);
    } else {
      mapa[k]!.trimestres.add(m);
    }
  }
  return mapa.values.toList();
}

class DocenteMaterialesMateriasScreen extends ConsumerStatefulWidget {
  const DocenteMaterialesMateriasScreen({super.key});

  @override
  ConsumerState<DocenteMaterialesMateriasScreen> createState() => _DocenteMaterialesMateriasScreenState();
}

class _DocenteMaterialesMateriasScreenState extends ConsumerState<DocenteMaterialesMateriasScreen> {
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    const materialOrange = Color(0xFFF97316);

    final materiasAsync = ref.watch(misMateriasNotasProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Materiales Didácticos', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misMateriasNotasProvider),
        child: materiasAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(child: Text('Error al cargar materias: $e', style: const TextStyle(color: Colors.red))),
            ],
          ),
          data: (materias) {
            if (materias.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(32),
                children: const [
                  Center(
                    child: Text(
                      'No tienes materias asignadas en este ciclo.',
                      style: TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }

            final cursos = _agruparCursos(materias);
            final filtrados = cursos.where((c) {
              if (_busqueda.isEmpty) return true;
              final q = _busqueda.toLowerCase();
              return c.materia.materiaNombre.toLowerCase().contains(q) ||
                  c.materia.gradoNombre.toLowerCase().contains(q) ||
                  c.materia.paraleloNombre.toLowerCase().contains(q);
            }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // ── Banner Institucional ───────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFFFACC15), Color(0xFFD97706)]
                          : const [Color(0xFF0288D1), Color(0xFF01579B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: (isDark ? Colors.black : Colors.white).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.folder_shared_rounded,
                          size: 30,
                          color: isDark ? const Color(0xFF141414) : Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Recursos y Documentos',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF141414) : Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Sube guías, PDFs, videos y enlaces para que tus estudiantes los consulten en la app.',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF141414).withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.9),
                                fontSize: 12,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Barra de Búsqueda ─────────────────────────────────────────
                TextField(
                  onChanged: (v) => setState(() => _busqueda = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Buscar por materia o grado...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Título de Sección ─────────────────────────────────────────
                Row(
                  children: [
                    Text(
                      'TUS MATERIAS ASIGNADAS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${filtrados.length}',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // ── Lista de Cursos ────────────────────────────────────────────
                if (filtrados.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.search_off_rounded, size: 48, color: Colors.grey.withValues(alpha: 0.5)),
                          const SizedBox(height: 8),
                          const Text('No se encontraron materias con ese nombre', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  )
                else
                  ...filtrados.map((item) {
                    final mat = item.materia;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DocenteMateriaMaterialesScreen(
                                materia: mat,
                                trimestres: item.trimestres,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: materialOrange.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.menu_book_rounded,
                                  color: materialOrange,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mat.materiaNombre,
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: primary.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '${mat.gradoNombre} "${mat.paraleloNombre}"',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: primary,
                                            ),
                                          ),
                                        ),
                                        if (mat.turnoNombre.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          Text(
                                            '· ${mat.turnoNombre}',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}
