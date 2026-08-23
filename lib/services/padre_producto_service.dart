import 'api_client.dart';
import '../models/producto.dart';
import '../models/hijo_producto.dart';
import '../models/pedido_producto.dart';
import '../models/qr_pago.dart';

class PadreProductoService {
  static Future<List<HijoProductoInfo>> obtenerHijos() async {
    final response = await ApiClient.instance.get('/padre-p/productos/mis-hijos');
    final hijos = response.data['data']['hijos'] as List;
    return hijos.map((h) => HijoProductoInfo.fromJson(h)).toList();
  }

  static Future<List<Producto>> listarCatalogo({CategoriaProducto? categoria}) async {
    final response = await ApiClient.instance.get(
      '/padre-p/productos',
      queryParameters: categoria != null ? {'categoria': categoria.name} : null,
    );
    final productos = response.data['data']['productos'] as List;
    return productos.map((p) => Producto.fromJson(p)).toList();
  }

  /// Crea un pedido. `estudianteId` es opcional — si se omite queda como
  /// "compra general" (matricula_id null). Usa siempre el endpoint libre
  /// (/pedidos-producto), que soporta ambos casos en un único código.
  static Future<PedidoProducto> crearPedido({
    required List<Map<String, int>> items, // [{producto_variante_id, cantidad}]
    int? estudianteId,
  }) async {
    final response = await ApiClient.instance.post(
      '/padre-p/pedidos-producto',
      data: {
        'items': items,
        if (estudianteId != null) 'estudiante_id': estudianteId,
      },
    );
    return PedidoProducto.fromJson(response.data['data']['pedido']);
  }

  static Future<List<PedidoProducto>> obtenerMisPedidos({String? estado}) async {
    final response = await ApiClient.instance.get(
      '/padre-p/pedidos-producto',
      queryParameters: estado != null ? {'estado': estado} : null,
    );
    final pedidos = response.data['data']['pedidos'] as List;
    return pedidos.map((p) => PedidoProducto.fromJson(p)).toList();
  }

  static Future<QrPago> generarQr(int pedidoId) async {
    final response = await ApiClient.instance
        .post('/padre-p/pedido-producto/$pedidoId/generar-qr');
    return QrPago.fromJson(response.data['data']);
  }

  /// A diferencia de mensualidad/transporte, acá el backend usa
  /// PENDIENTE | PAGADO | INHABILITADO | SIN_QR (no "EXPIRADO").
  /// Se normaliza a EXPIRADO para reusar el mismo enum EstadoQr.
  static Future<EstadoQr> verificarEstadoQr(int pedidoId) async {
    final response = await ApiClient.instance
        .get('/padre-p/pedido-producto/$pedidoId/estado-qr');
    final estado = response.data['estado'] as String;
    return estadoQrFromString(estado == 'INHABILITADO' ? 'EXPIRADO' : estado);
  }
}