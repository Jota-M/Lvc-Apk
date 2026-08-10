import 'api_client.dart';
import '../models/hijo.dart';
import '../models/mensualidad.dart';
import '../models/qr_pago.dart';
import '../models/qr_pago_multiple.dart';
import '../models/qr_pago_familiar.dart';

class PadrePagosService {
  static Future<List<Hijo>> obtenerHijos() async {
    final response = await ApiClient.instance.get('/padre-p/hijos');
    final hijos = response.data['data']['hijos'] as List;
    return hijos.map((h) => Hijo.fromJson(h)).toList();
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
}