import 'api_client.dart';
import '../models/hijo.dart';
import '../models/mensualidad.dart';
import '../models/qr_pago.dart';
import '../models/qr_pago_multiple.dart';

class PagoService {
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
}