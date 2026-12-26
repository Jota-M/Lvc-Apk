class Hijo {
  final int estudianteId;
  final String estudianteCodigo;
  final String nombres;
  final String apellidos;
  final String? fotoUrl;
  final String? grado;
  final String? paralelo;
  final String? nivel;
  final int totalMensualidades;
  final int mensualidadesPagadas;
  final int mensualidadesPendientes;
  final int? matriculaId;
  final int? periodoAcademicoId;
  final int? padreFamiliaId;

  Hijo({
    required this.estudianteId,
    required this.estudianteCodigo,
    required this.nombres,
    required this.apellidos,
    this.fotoUrl,
    this.grado,
    this.paralelo,
    this.nivel,
    required this.totalMensualidades,
    required this.mensualidadesPagadas,
    required this.mensualidadesPendientes,
    this.matriculaId,
    this.periodoAcademicoId,
    this.padreFamiliaId,
  });

  String get nombreCompleto => '$nombres $apellidos';

  String get primerApellido {
    final trimmed = apellidos.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get nombreCorto {
    final trimmedNombre = nombres.trim();
    final primerNombre = trimmedNombre.isEmpty
        ? ''
        : trimmedNombre.split(RegExp(r'\s+')).first;
    final apellido = primerApellido;
    return [primerNombre, apellido].where((p) => p.isNotEmpty).join(' ');
  }

  factory Hijo.fromJson(
    Map<String, dynamic> json, {
    int? defaultPadreFamiliaId,
  }) {
    final rawPadreFamiliaId =
        json['padre_familia_id'] ?? json['padre_id'] ?? defaultPadreFamiliaId;
    return Hijo(
      estudianteId: json['estudiante_id'],
      estudianteCodigo: json['estudiante_codigo'] ?? '',
      nombres: json['nombres'] ?? '',
      apellidos: json['apellidos'] ?? '',
      fotoUrl: json['foto_url'],
      grado: json['grado'],
      paralelo: json['paralelo'],
      nivel: json['nivel'],
      totalMensualidades: int.tryParse('${json['total_mensualidades']}') ?? 0,
      mensualidadesPagadas:
          int.tryParse('${json['mensualidades_pagadas']}') ?? 0,
      mensualidadesPendientes:
          int.tryParse('${json['mensualidades_pendientes']}') ?? 0,
      matriculaId: json['matricula_id'] == null
          ? null
          : int.tryParse('${json['matricula_id']}'),
      periodoAcademicoId: json['periodo_academico_id'] == null
          ? null
          : int.tryParse('${json['periodo_academico_id']}'),
      padreFamiliaId: rawPadreFamiliaId == null
          ? null
          : int.tryParse('$rawPadreFamiliaId'),
    );
  }
}