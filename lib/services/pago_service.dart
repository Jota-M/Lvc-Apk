import 'api_client.dart';
import '../models/hijo.dart';
import '../models/mensualidad.dart';
import '../models/qr_pago.dart';

class PagoService {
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
}