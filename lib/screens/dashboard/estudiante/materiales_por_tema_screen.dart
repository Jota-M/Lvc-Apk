import 'package:flutter/material.dart';
import 'materiales_list_view.dart';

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
    return Scaffold(
      appBar: AppBar(title: Text(temaTitulo)),
      body: MaterialesListView(asignacionDocenteId: asignacionDocenteId, temaId: temaId),
    );
  }
}