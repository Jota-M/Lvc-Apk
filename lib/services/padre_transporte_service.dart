import 'api_client.dart';
import '../models/hijo_transporte.dart';
import '../models/cuota_transporte.dart';
import '../models/qr_pago.dart';
import '../models/qr_transporte_familiar.dart';

/// Análogo a PadrePagosService pero para el módulo de transporte.
/// El QR individual reusa el modelo QrPago (misma forma de respuesta
/// del backend: imagenQr, alias, monto, mes, estudiante, qr_expiracion),
/// así que no hace falta un QrPagoTransporte aparte.
class PadreTransporteService {
  static Future<List<HijoTransporte>> obtenerHijos() async {
    final response = await ApiClient.instance.get('/padre-p/transporte/hijos');
    final hijos = response.data['data']['hijos'] as List;
    return hijos.map((h) => HijoTransporte.fromJson(h)).toList();
  }

  static Future<List<CuotaTransporte>> obtenerCuotas(int estudianteId) async {
    final response = await ApiClient.instance
        .get('/padre-p/transporte/hijos/$estudianteId/cuotas');
    final cuotas = response.data['data']['cuotas'] as List;
    return cuotas.map((c) => CuotaTransporte.fromJson(c)).toList();
  }

  // ── QR de una sola cuota ──

  static Future<QrPago> generarQr(int pagoId) async {
    final response = await ApiClient.instance
        .post('/padre-p/transporte/$pagoId/generar-qr');
    return QrPago.fromJson(response.data['data']);
  }

  static Future<EstadoQr> verificarEstadoQr(int pagoId) async {
    final response = await ApiClient.instance
        .get('/padre-p/transporte/$pagoId/estado-qr');
    return estadoQrFromString(response.data['estado']);
  }

  static Future<void> cancelarQr(int pagoId) async {
    await ApiClient.instance
        .delete('/padre-p/transporte/$pagoId/cancelar-qr');
  }

  // ── QR de varias cuotas juntas (mismo hijo o varios) ──
  // El backend exige mínimo 2 cuotas; no distingue si son del mismo
  // hijo o de varios, así que este único endpoint cubre ambos casos.

  static Future<QrTransporteFamiliar> generarQrFamiliar(List<int> pagoIds) async {
    final response = await ApiClient.instance.post(
      '/padre-p/transporte/cuotas/generar-qr-familiar',
      data: {'pago_ids': pagoIds},
    );
    return QrTransporteFamiliar.fromJson(response.data['data']);
  }

  static Future<EstadoQr> verificarEstadoQrFamiliar(String alias) async {
    final response = await ApiClient.instance.get(
      '/padre-p/transporte/cuotas/estado-qr-multiple',
      queryParameters: {'alias': alias},
    );
    return estadoQrFromString(response.data['estado']);
  }

  static Future<void> cancelarQrFamiliar(List<int> pagoIds) async {
    for (final id in pagoIds) {
      await cancelarQr(id);
    }
  }
}