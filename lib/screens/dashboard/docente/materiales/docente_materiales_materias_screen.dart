// lib/screens/dashboard/docente/materiales/docente_materiales_materias_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../widgets/docente_module_ui.dart';
import 'docente_materia_materiales_screen.dart';

class _CursoMateriaItem {
  final MateriaDocenteNotas materia;
  final List<MateriaDocenteNotas> trimestres;

  _CursoMateriaItem({
    required this.materia,
    required this.trimestres,
  });

  String get key =>
      '${materia.materiaNombre}|${materia.gradoNombre}|${materia.paraleloNombre}';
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
  ConsumerState<DocenteMaterialesMateriasScreen> createState() =>
      _DocenteMaterialesMateriasScreenState();
}

class _DocenteMaterialesMateriasScreenState
    extends ConsumerState<DocenteMaterialesMateriasScreen> {
  final _searchController = TextEditingController();
  String _busqueda = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    const materialOrange = Color(0xFFF97316);
    final materiasAsync = ref.watch(misMateriasNotasProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Materiales',
                subtitulo: 'Recursos y documentos',
                trailingIcon: Icons.folder_outlined,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async =>
                      ref.invalidate(misMateriasNotasProvider),
                  child: materiasAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (e, _) => DocentePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'Error al cargar materias.\n$e',
                      onRetry: () => ref.invalidate(misMateriasNotasProvider),
                    ),
                    data: (materias) {
                      if (materias.isEmpty) {
                        return const DocentePullToRefreshState(
                          icon: Icons.folder_off_outlined,
                          mensaje:
                              'No tienes materias asignadas en este ciclo.',
                        );
                      }

                      final cursos = _agruparCursos(materias);
                      final filtrados = cursos.where((c) {
                        if (_busqueda.isEmpty) return true;
                        final q = _busqueda.toLowerCase();
                        return c.materia.materiaNombre
                                .toLowerCase()
                                .contains(q) ||
                            c.materia.gradoNombre.toLowerCase().contains(q) ||
                            c.materia.paraleloNombre.toLowerCase().contains(q);
                      }).toList();

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          DocenteSearchField(
                            controller: _searchController,
                            hintText: 'Buscar por materia o grado...',
                            onChanged: (v) =>
                                setState(() => _busqueda = v.trim()),
                            onClear: () => setState(() => _busqueda = ''),
                          ),
                          const SizedBox(height: 16),
                          DocenteSectionHeader(
                            icon: Icons.folder_shared_rounded,
                            titulo: 'Tus materias',
                            countLabel: '${filtrados.length}',
                          ),
                          const SizedBox(height: 12),
                          if (filtrados.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: SelectorHijosStateCard(
                                icon: Icons.search_off_rounded,
                                mensaje:
                                    'No se encontraron materias con ese nombre.',
                              ),
                            )
                          else
                            ...filtrados.map((item) {
                              final mat = item.materia;
                              return DocenteSurfaceCard(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          DocenteMateriaMaterialesScreen(
                                        materia: mat,
                                        trimestres: item.trimestres,
                                      ),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    const DocenteIconBox(
                                      icon: Icons.menu_book_rounded,
                                      color: materialOrange,
                                      size: 46,
                                      iconSize: 23,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            mat.materiaNombre,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                              color: p.titleColor,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              DocenteBadgePill(
                                                label:
                                                    '${mat.gradoNombre} "${mat.paraleloNombre}"',
                                              ),
                                              if (mat.turnoNombre.isNotEmpty)
                                                Text(
                                                  '· ${mat.turnoNombre}',
                                                  style: TextStyle(
                                                    fontSize: 11.8,
                                                    fontWeight: FontWeight.w600,
                                                    color: p.subtitleColor,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: p.accent.withValues(
                                          alpha: p.isDark ? 0.16 : 0.12,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.chevron_right_rounded,
                                        color: accentText,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      );
                    },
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
