import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/hijo.dart';
import '../models/mensualidad.dart';
import '../models/qr_pago.dart';
import '../models/qr_pago_multiple.dart';
import '../models/qr_pago_familiar.dart';
import '../models/solicitud_factura.dart';

class PadrePagosService {
  static Future<List<Hijo>> obtenerHijos() async {
    final response = await ApiClient.instance.get('/padre-p/hijos');
    final data = response.data['data'] as Map<String, dynamic>;
    final rawPadreFamiliaId = data['padre_familia_id'] ??
        data['padre_id'] ??
        (data['padre'] is Map
            ? (data['padre']['padre_familia_id'] ?? data['padre']['id'])
            : null);
    final padreFamiliaId =
        rawPadreFamiliaId == null ? null : int.tryParse('$rawPadreFamiliaId');
    final hijos = data['hijos'] as List;
    return hijos
        .map(
          (h) => Hijo.fromJson(
            h as Map<String, dynamic>,
            defaultPadreFamiliaId: padreFamiliaId,
          ),
        )
        .toList();
  }

  static Future<List<Mensualidad>> obtenerMensualidades(int estudianteId) async {
    final response = await ApiClient.instance
        .get('/padre-p/hijos/$estudianteId/mensualidades');
    final mensualidades = response.data['data']['mensualidades'] as List;
    return mensualidades.map((m) => Mensualidad.fromJson(m)).toList();
  }

  // ── QR de una sola mensualidad ──

  static Future<QrPago> generarQr(int mensualidadId) async {
    final response = await ApiClient.instance
        .post('/padre-p/mensualidad/$mensualidadId/generar-qr');
    return QrPago.fromJson(response.data['data']);
  }

  static Future<EstadoQr> verificarEstadoQr(int mensualidadId) async {
    final response = await ApiClient.instance
        .get('/padre-p/mensualidad/$mensualidadId/estado-qr');
    return estadoQrFromString(response.data['estado']);
  }

  static Future<void> cancelarQr(int mensualidadId) async {
    await ApiClient.instance
        .delete('/padre-p/mensualidad/$mensualidadId/cancelar-qr');
  }

  // ── QR de varias mensualidades juntas (pagar todo de un hijo) ──

  static Future<QrPagoMultiple> generarQrMultiple({
    required int estudianteId,
    required List<int> mensualidadIds,
  }) async {
    final response = await ApiClient.instance.post(
      '/padre-p/mensualidades/generar-qr-multiple',
      data: {
        'estudiante_id': estudianteId,
        'mensualidad_ids': mensualidadIds,
      },
    );
    return QrPagoMultiple.fromJson(response.data['data']);
  }

  static Future<EstadoQr> verificarEstadoQrMultiple(String alias) async {
    final response = await ApiClient.instance.get(
      '/padre-p/mensualidades/estado-qr-multiple',
      queryParameters: {'alias': alias},
    );
    return estadoQrFromString(response.data['estado']);
  }

  static Future<void> cancelarQrMultiple(List<int> mensualidadIds) async {
    for (final id in mensualidadIds) {
      await cancelarQr(id);
    }
  }

  // ── QR familiar (mensualidades de varios hijos en un mismo QR) ──
  // El backend exige mínimo 2 mensualidades; no hace falta mandar
  // estudiante_id — lo deduce por cada mensualidad y valida que todas
  // sean de hijos de este padre.

  static Future<QrPagoFamiliar> generarQrFamiliar(List<int> mensualidadIds) async {
    final response = await ApiClient.instance.post(
      '/padre-p/mensualidades/generar-qr-familiar',
      data: {'mensualidad_ids': mensualidadIds},
    );
    return QrPagoFamiliar.fromJson(response.data['data']);
  }

  /// Reusa el mismo endpoint de estado que el QR múltiple normal —
  /// el backend identifica el pago familiar por el alias, no por la ruta.
  static Future<EstadoQr> verificarEstadoQrFamiliar(String alias) =>
      verificarEstadoQrMultiple(alias);

  /// Reusa el mismo cancelado por-mensualidad que el QR múltiple normal.
  static Future<void> cancelarQrFamiliar(List<int> mensualidadIds) =>
      cancelarQrMultiple(mensualidadIds);

  // ── Historial de pagos: recibo digital + solicitud de factura ──
  // Mismos endpoints que consume la web de referencia (financiero/historial).

  /// Trae todas las solicitudes de factura del padre logueado (de todos
  /// sus hijos), para poder cruzarlas por `pago_mensualidad_id` en la UI.
  static Future<List<SolicitudFactura>> obtenerSolicitudesFactura() async {
    final response = await ApiClient.instance.get('/padre-p/solicitudes-factura');
    final solicitudes = response.data['data']['solicitudes'] as List;
    return solicitudes.map((s) => SolicitudFactura.fromJson(s)).toList();
  }

  /// Pide la factura de un pago puntual. El admin la sube después y
  /// queda disponible para descarga desde `obtenerSolicitudesFactura`.
  static Future<void> solicitarFactura(int pagoId) async {
    final response = await ApiClient.instance
        .post('/padre-p/pago/$pagoId/solicitar-factura');
    if (response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'No se pudo enviar la solicitud');
    }
  }

  /// Descarga el comprobante digital (recibo) de un pago como bytes PDF,
  /// listos para guardar/compartir con `mostrarOpcionesDescarga`.
  static Future<List<int>> descargarReciboPdf(int pagoId) async {
    final response = await ApiClient.instance.get<List<int>>(
      '/padre-p/pago/$pagoId/recibo-pdf',
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data!;
  }

  /// Descarga los bytes de una factura ya subida por el admin. Es una
  /// URL externa (ej. Cloudinary), no un endpoint de nuestra API, así
  /// que usa un Dio limpio sin el interceptor de Authorization.
  static Future<List<int>> descargarArchivoExterno(String url) async {
    final response = await Dio().get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data!;
  }
}