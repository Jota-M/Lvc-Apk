/// Estados posibles de un pedido — coincide con EstadoPedidoProducto de la web.
enum EstadoPedidoProducto { pendientePago, pagado, entregado, cancelado, expirado }

EstadoPedidoProducto estadoPedidoFromString(String value) => switch (value) {
  'pendiente_pago' => EstadoPedidoProducto.pendientePago,
  'pagado' => EstadoPedidoProducto.pagado,
  'entregado' => EstadoPedidoProducto.entregado,
  'cancelado' => EstadoPedidoProducto.cancelado,
  'expirado' => EstadoPedidoProducto.expirado,
  _ => EstadoPedidoProducto.pendientePago,
};

class PedidoProductoDetalle {
  final int productoVarianteId;
  final int cantidad;
  final double precioUnitario;
  final String? productoNombre;
  final String? talla;
  final String? color;

  PedidoProductoDetalle({
    required this.productoVarianteId,
    required this.cantidad,
    required this.precioUnitario,
    this.productoNombre,
    this.talla,
    this.color,
  });

  factory PedidoProductoDetalle.fromJson(Map<String, dynamic> json) => PedidoProductoDetalle(
    productoVarianteId: json['producto_variante_id'],
    cantidad: int.tryParse('${json['cantidad']}') ?? 0,
    precioUnitario: double.tryParse('${json['precio_unitario']}') ?? 0,
    productoNombre: json['producto_nombre'],
    talla: json['talla'],
    color: json['color'],
  );
}

/// Pedido de la tienda — puede estar asociado a un hijo (matricula_id) o
/// ser una "compra general" (matricula_id null).
class PedidoProducto {
  final int id;
  final String codigoPedido;
  final double montoTotal;
  final EstadoPedidoProducto estado;
  final DateTime fechaPedido;
  final DateTime? fechaLimitePago;
  final String? nombres;
  final String? apellidos;
  final List<PedidoProductoDetalle> detalle;

  PedidoProducto({
    required this.id,
    required this.codigoPedido,
    required this.montoTotal,
    required this.estado,
    required this.fechaPedido,
    this.fechaLimitePago,
    this.nombres,
    this.apellidos,
    required this.detalle,
  });

  String? get nombreEstudiante => nombres != null ? '$nombres $apellidos' : null;

  factory PedidoProducto.fromJson(Map<String, dynamic> json) => PedidoProducto(
    id: json['id'],
    codigoPedido: json['codigo_pedido'] ?? '',
    montoTotal: double.tryParse('${json['monto_total']}') ?? 0,
    estado: estadoPedidoFromString(json['estado'] ?? 'pendiente_pago'),
    fechaPedido: DateTime.parse(json['fecha_pedido']),
    fechaLimitePago:
    json['fecha_limite_pago'] != null ? DateTime.parse(json['fecha_limite_pago']) : null,
    nombres: json['nombres'],
    apellidos: json['apellidos'],
    detalle: (json['detalle'] as List? ?? [])
        .map((d) => PedidoProductoDetalle.fromJson(d as Map<String, dynamic>))
        .toList(),
  );
}