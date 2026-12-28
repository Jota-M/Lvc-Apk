import 'package:flutter/material.dart';
import 'materiales_list_view.dart';
import 'widgets/estudiante_module_ui.dart';

class MaterialesPorTemaScreen extends StatelessWidget {
  const MaterialesPorTemaScreen({
    super.key,
    required this.asignacionDocenteId,
    required this.temaId,
    required this.temaTitulo,
  });

  final int asignacionDocenteId;
  final int temaId;
  final String temaTitulo;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: temaTitulo,
                subtitulo: 'Materiales del tema',
                trailingIcon: Icons.folder_open_rounded,
              ),
              Expanded(
                child: MaterialesListView(
                  asignacionDocenteId: asignacionDocenteId,
                  temaId: temaId,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
