/// Hijo del padre, para el selector opcional en el checkout de la tienda.
/// Elegir un hijo asocia el pedido a su matrícula; si no se elige
/// ninguno, el pedido queda como "compra general" (matricula_id null).
class HijoProductoInfo {
  final int estudianteId;
  final String nombres;
  final String apellidos;
  final String? fotoUrl;
  final String? grado;
  final String? paralelo;

  HijoProductoInfo({
    required this.estudianteId,
    required this.nombres,
    required this.apellidos,
    this.fotoUrl,
    this.grado,
    this.paralelo,
  });

  String get nombreCompleto => '$nombres $apellidos';

  String? get gradoParalelo {
    if (grado == null) return null;
    return paralelo != null ? '$grado "$paralelo"' : grado;
  }

  factory HijoProductoInfo.fromJson(Map<String, dynamic> json) => HijoProductoInfo(
    estudianteId: int.tryParse('${json['estudiante_id']}') ?? 0,
    nombres: json['nombres'] ?? '',
    apellidos: json['apellidos'] ?? '',
    fotoUrl: json['foto_url'],
    grado: json['grado'],
    paralelo: json['paralelo'],
  );
}