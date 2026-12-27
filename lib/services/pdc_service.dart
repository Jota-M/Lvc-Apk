// lib/services/pdc_service.dart
import 'package:dio/dio.dart';
import '../models/pdc.dart';
import 'api_client.dart';

/// Servicio del módulo PDC (Plan de Desarrollo Curricular con IA).
/// Mismas rutas que `pdcService.ts` en el cliente web.
class PdcService {
  static const String _base = '/api/docente/pdc';

  static Future<PdcCuota> obtenerCuota() async {
    final res = await ApiClient.instance.get('$_base/cuota');
    return PdcCuota.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  static Future<List<PdcOpcionDocente>> obtenerOpciones() async {
    final res = await ApiClient.instance.get('$_base/opciones');
    final lista = (res.data['data']['opciones'] as List?) ?? [];
    return lista
        .map((e) => PdcOpcionDocente.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<int> siguienteNumero({
    required int periodoAcademicoId,
    required int gradoMateriaId,
    required int trimestre,
  }) async {
    final res = await ApiClient.instance.get(
      '$_base/siguiente-numero',
      queryParameters: {
        'periodo_academico_id': periodoAcademicoId,
        'grado_materia_id': gradoMateriaId,
        'trimestre': trimestre,
      },
    );
    final raw = res.data['data']['siguiente'];
    if (raw is int) return raw;
    return int.tryParse('$raw') ?? 1;
  }

  static Future<PdcListaResponse> listar({
    int page = 1,
    int limit = 20,
    int? trimestre,
    PdcEstado? estado,
    String? q,
  }) async {
    final res = await ApiClient.instance.get(
      _base,
      queryParameters: {
        'page': page,
        'limit': limit,
        'trimestre': ?trimestre,
        if (estado != null) 'estado': estado.valor,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      },
    );
    return PdcListaResponse.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  static Future<PdcDetalle> obtenerPorId(int id) async {
    final res = await ApiClient.instance.get('$_base/$id');
    return PdcDetalle.fromJson(res.data['data']['pdc'] as Map<String, dynamic>);
  }

  static Future<PdcDetalle> crear(CrearPdcPayload payload) async {
    final res = await ApiClient.instance.post(
      _base,
      data: payload.toJson(),
      options: Options(
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 120),
      ),
    );
    return PdcDetalle.fromJson(res.data['data']['pdc'] as Map<String, dynamic>);
  }

  static Future<({int version, String actualizadoEn})> guardarContenido(
    int id, {
    required PdcContenido contenido,
    required int version,
  }) async {
    final res = await ApiClient.instance.patch(
      '$_base/$id',
      data: {
        'contenido': contenido.toJson(),
        'version': version,
      },
    );
    final data = res.data['data'] as Map<String, dynamic>;
    final rawVersion = data['version'];
    return (
      version: rawVersion is int ? rawVersion : int.tryParse('$rawVersion') ?? version,
      actualizadoEn: data['actualizado_en']?.toString() ?? '',
    );
  }

  static Future<PdcDetalle> regenerar(
    int id, {
    required PdcAlcanceRegenerar alcance,
    int? indiceSemana,
    String? restriccion,
  }) async {
    final res = await ApiClient.instance.post(
      '$_base/$id/regenerar',
      data: {
        'alcance': alcance.valor,
        if (alcance == PdcAlcanceRegenerar.semana && indiceSemana != null)
          'indice_semana': indiceSemana,
        if (restriccion != null && restriccion.trim().isNotEmpty)
          'restriccion': restriccion.trim(),
      },
      options: Options(
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 120),
      ),
    );
    return PdcDetalle.fromJson(res.data['data']['pdc'] as Map<String, dynamic>);
  }

  static Future<PdcDetalle> deshacer(int id) async {
    final res = await ApiClient.instance.post('$_base/$id/deshacer');
    return PdcDetalle.fromJson(res.data['data']['pdc'] as Map<String, dynamic>);
  }

  static Future<PdcDetalle> duplicar(int id) async {
    final res = await ApiClient.instance.post('$_base/$id/duplicar');
    return PdcDetalle.fromJson(res.data['data']['pdc'] as Map<String, dynamic>);
  }

  static Future<PdcDetalle> cambiarEstado(int id, PdcEstado estado) async {
    final res = await ApiClient.instance.post(
      '$_base/$id/estado',
      data: {'estado': estado.valor},
    );
    return PdcDetalle.fromJson(res.data['data']['pdc'] as Map<String, dynamic>);
  }

  static Future<void> eliminar(int id) async {
    await ApiClient.instance.delete('$_base/$id');
  }

  static Future<List<int>> exportarBytes(int id, String formato) async {
    final res = await ApiClient.instance.get<List<int>>(
      '$_base/$id/exportar',
      queryParameters: {'formato': formato},
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
    return res.data ?? const [];
  }
}
