/// Fila del boletín de un trimestre (una por materia).
/// Viene del stored procedure `boletin_notas()` — mismos campos
/// que consume el frontend web (ver BoletinItem en notasTypes.ts).
class BoletinItem {
  final String materiaNombre;
  final String materiaCodigo;
  final double? notaSer;
  final double? notaSaber;
  final double? notaHacer;
  final double? notaAuto;
  final double? notaFinal;
  final double notaMinima;
  final bool aprobado;
  final String estadoPeriodo;

  BoletinItem({
    required this.materiaNombre,
    required this.materiaCodigo,
    this.notaSer,
    this.notaSaber,
    this.notaHacer,
    this.notaAuto,
    this.notaFinal,
    required this.notaMinima,
    required this.aprobado,
    required this.estadoPeriodo,
  });

  /// Postgres devuelve columnas NUMERIC como String (para no perder
  /// precisión decimal), así que hay que parsear en vez de castear.
  static double? _num(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  factory BoletinItem.fromJson(Map<String, dynamic> json) => BoletinItem(
    materiaNombre: json['materia_nombre'] ?? '',
    materiaCodigo: json['materia_codigo'] ?? '',
    notaSer: _num(json['nota_ser']),
    notaSaber: _num(json['nota_saber']),
    notaHacer: _num(json['nota_hacer']),
    notaAuto: _num(json['nota_auto']),
    notaFinal: _num(json['nota_final']),
    notaMinima: _num(json['nota_minima']) ?? 51,
    aprobado: json['aprobado'] ?? false,
    estadoPeriodo: json['estado_periodo'] ?? '',
  );
}