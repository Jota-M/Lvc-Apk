// lib/models/seguimiento_docente.dart
import 'seguimiento.dart';
export 'seguimiento.dart' show NivelRelevancia, NivelRelevanciaX;

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

bool _bool(dynamic v, [bool def = false]) {
  if (v == null) return def;
  if (v is bool) return v;
  if (v is int) return v == 1;
  if (v is String) return v.toLowerCase() == 'true' || v == '1';
  return def;
}

extension NivelRelevanciaValorX on NivelRelevancia {
  String get valor {
    switch (this) {
      case NivelRelevancia.urgente:
        return 'urgente';
      case NivelRelevancia.requiereAtencion:
        return 'requiere_atencion';
      case NivelRelevancia.informativo:
        return 'informativo';
    }
  }
}

class CategoriaObservacion {
  final int id;
  final String nombre;
  final String codigo;
  final String? descripcion;
  final String color;
  final String icono;
  final int orden;
  final bool activo;
  final int? totalPlantillas;

  const CategoriaObservacion({
    required this.id,
    required this.nombre,
    required this.codigo,
    this.descripcion,
    required this.color,
    required this.icono,
    required this.orden,
    required this.activo,
    this.totalPlantillas,
  });

  factory CategoriaObservacion.fromJson(Map<String, dynamic> j) =>
      CategoriaObservacion(
        id: _int(j['id']),
        nombre: j['nombre']?.toString() ?? '',
        codigo: j['codigo']?.toString() ?? '',
        descripcion: j['descripcion']?.toString(),
        color: j['color']?.toString() ?? '#0288D1',
        icono: j['icono']?.toString() ?? 'info',
        orden: _int(j['orden']),
        activo: _bool(j['activo'], true),
        totalPlantillas:
            j['total_plantillas'] == null ? null : _int(j['total_plantillas']),
      );
}

class PlantillaObservacion {
  final int id;
  final int categoriaObservacionId;
  final String texto;
  final NivelRelevancia nivelRelevancia;
  final int orden;
  final bool activo;
  final String? categoriaNombre;
  final String? categoriaColor;

  const PlantillaObservacion({
    required this.id,
    required this.categoriaObservacionId,
    required this.texto,
    required this.nivelRelevancia,
    required this.orden,
    required this.activo,
    this.categoriaNombre,
    this.categoriaColor,
  });

  factory PlantillaObservacion.fromJson(Map<String, dynamic> j) =>
      PlantillaObservacion(
        id: _int(j['id']),
        categoriaObservacionId: _int(j['categoria_observacion_id']),
        texto: j['texto']?.toString() ?? '',
        nivelRelevancia:
            NivelRelevanciaX.fromString(j['nivel_relevancia']?.toString()),
        orden: _int(j['orden']),
        activo: _bool(j['activo'], true),
        categoriaNombre: j['categoria_nombre']?.toString(),
        categoriaColor: j['categoria_color']?.toString(),
      );
}

class ResumenEstudianteAsignacion {
  final int matriculaId;
  final String estudianteNombres;
  final String estudianteApellidos;
  final String estudianteCodigo;
  final int totalObs;
  final int informativos;
  final int requierenAtencion;
  final int urgentes;
  final int visiblesPadre;
  final int noAcusados;
  final DateTime? ultimaObsFecha;

  const ResumenEstudianteAsignacion({
    required this.matriculaId,
    required this.estudianteNombres,
    required this.estudianteApellidos,
    required this.estudianteCodigo,
    required this.totalObs,
    required this.informativos,
    required this.requierenAtencion,
    required this.urgentes,
    required this.visiblesPadre,
    required this.noAcusados,
    this.ultimaObsFecha,
  });

  String get nombreCompleto {
    final ap = estudianteApellidos.trim();
    final nom = estudianteNombres.trim();
    if (ap.isEmpty) return nom;
    if (nom.isEmpty) return ap;
    return '$ap, $nom';
  }

  String get iniciales {
    final n = estudianteNombres.trim().isNotEmpty
        ? estudianteNombres.trim()[0].toUpperCase()
        : '';
    final a = estudianteApellidos.trim().isNotEmpty
        ? estudianteApellidos.trim()[0].toUpperCase()
        : '';
    final res = '$n$a';
    return res.isEmpty ? '?' : res;
  }

  factory ResumenEstudianteAsignacion.fromJson(Map<String, dynamic> j) =>
      ResumenEstudianteAsignacion(
        matriculaId: _int(j['matricula_id']),
        estudianteNombres: j['estudiante_nombres']?.toString() ?? '',
        estudianteApellidos: j['estudiante_apellidos']?.toString() ?? '',
        estudianteCodigo: j['estudiante_codigo']?.toString() ?? '',
        totalObs: _int(j['total_obs']),
        informativos: _int(j['informativos']),
        requierenAtencion: _int(j['requieren_atencion']),
        urgentes: _int(j['urgentes']),
        visiblesPadre: _int(j['visibles_padre']),
        noAcusados: _int(j['no_acusados']),
        ultimaObsFecha: j['ultima_obs_fecha'] == null
            ? null
            : DateTime.tryParse(j['ultima_obs_fecha'].toString()),
      );
}

class LineaTiempoItem {
  final int observacionId;
  final String codigoObservacion;
  final DateTime fechaOcurrencia;
  final String categoriaNombre;
  final String categoriaColor;
  final NivelRelevancia nivelRelevancia;
  final String descripcion;
  final String? materiaNombre;
  final String docenteNombres;
  final bool visibleParaPadre;
  final DateTime? fechaPublicacion;
  final bool acuseLeido;
  final DateTime? fechaLectura;
  final String? comentarioPadre;
  final bool notificadoWhatsapp;
  final int totalEnviosWhatsapp;
  final DateTime? ultimoEnvioWhatsapp;

  const LineaTiempoItem({
    required this.observacionId,
    required this.codigoObservacion,
    required this.fechaOcurrencia,
    required this.categoriaNombre,
    required this.categoriaColor,
    required this.nivelRelevancia,
    required this.descripcion,
    this.materiaNombre,
    required this.docenteNombres,
    required this.visibleParaPadre,
    this.fechaPublicacion,
    required this.acuseLeido,
    this.fechaLectura,
    this.comentarioPadre,
    this.notificadoWhatsapp = false,
    this.totalEnviosWhatsapp = 0,
    this.ultimoEnvioWhatsapp,
  });

  factory LineaTiempoItem.fromJson(Map<String, dynamic> j) => LineaTiempoItem(
        observacionId: _int(j['observacion_id']),
        codigoObservacion: j['codigo_observacion']?.toString() ?? '',
        fechaOcurrencia:
            DateTime.tryParse(j['fecha_ocurrencia']?.toString() ?? '') ??
                DateTime.now(),
        categoriaNombre: j['categoria_nombre']?.toString() ?? '',
        categoriaColor: j['categoria_color']?.toString() ?? '#0288D1',
        nivelRelevancia:
            NivelRelevanciaX.fromString(j['nivel_relevancia']?.toString()),
        descripcion: j['descripcion']?.toString() ?? '',
        materiaNombre: j['materia_nombre']?.toString(),
        docenteNombres: j['docente_nombres']?.toString() ?? '',
        visibleParaPadre: _bool(j['visible_para_padre']),
        fechaPublicacion: j['fecha_publicacion'] == null
            ? null
            : DateTime.tryParse(j['fecha_publicacion'].toString()),
        acuseLeido: _bool(j['acuse_leido']),
        fechaLectura: j['fecha_lectura'] == null
            ? null
            : DateTime.tryParse(j['fecha_lectura'].toString()),
        comentarioPadre: j['comentario_padre']?.toString(),
        notificadoWhatsapp: _bool(j['notificado_whatsapp']),
        totalEnviosWhatsapp: _int(j['total_envios_whatsapp']),
        ultimoEnvioWhatsapp: j['ultimo_envio_whatsapp'] == null
            ? null
            : DateTime.tryParse(j['ultimo_envio_whatsapp'].toString()),
      );
}

class PadreWhatsAppInfo {
  final int padreId;
  final String nombreCompleto;
  final String? parentesco;
  final String? celular;
  final bool esTutorPrincipal;
  final int prioridadContacto;
  final bool recibeNotificaciones;
  final String? numeroNormalizado;
  final bool puedeNotificar;

  const PadreWhatsAppInfo({
    required this.padreId,
    required this.nombreCompleto,
    this.parentesco,
    this.celular,
    required this.esTutorPrincipal,
    required this.prioridadContacto,
    required this.recibeNotificaciones,
    this.numeroNormalizado,
    required this.puedeNotificar,
  });

  factory PadreWhatsAppInfo.fromJson(Map<String, dynamic> j) =>
      PadreWhatsAppInfo(
        padreId: _int(j['padre_id']),
        nombreCompleto: j['nombre_completo']?.toString() ?? '',
        parentesco: j['parentesco']?.toString(),
        celular: j['celular']?.toString(),
        esTutorPrincipal: _bool(j['es_tutor_principal']),
        prioridadContacto: _int(j['prioridad_contacto'], 1),
        recibeNotificaciones: _bool(j['recibe_notificaciones']),
        numeroNormalizado: j['numero_normalizado']?.toString(),
        puedeNotificar: _bool(j['puede_notificar']),
      );
}

class ResultadoEnvioWhatsAppPadre {
  final int padreId;
  final String nombreCompleto;
  final String celular;
  final bool success;
  final String? error;

  const ResultadoEnvioWhatsAppPadre({
    required this.padreId,
    required this.nombreCompleto,
    required this.celular,
    required this.success,
    this.error,
  });

  factory ResultadoEnvioWhatsAppPadre.fromJson(Map<String, dynamic> j) =>
      ResultadoEnvioWhatsAppPadre(
        padreId: _int(j['padre_id']),
        nombreCompleto: j['nombre_completo']?.toString() ?? '',
        celular: j['celular']?.toString() ?? '',
        success: _bool(j['success']),
        error: j['error']?.toString(),
      );
}

class ResultadoNotificacionWhatsApp {
  final bool success;
  final int totalDestinatarios;
  final int enviados;
  final int fallidos;
  final List<ResultadoEnvioWhatsAppPadre> resultados;
  final String message;
  final bool? visibleParaPadre;

  const ResultadoNotificacionWhatsApp({
    required this.success,
    required this.totalDestinatarios,
    required this.enviados,
    required this.fallidos,
    required this.resultados,
    required this.message,
    this.visibleParaPadre,
  });

  factory ResultadoNotificacionWhatsApp.fromJson(
    Map<String, dynamic> j, {
    String? fallbackMessage,
  }) =>
      ResultadoNotificacionWhatsApp(
        success: _bool(j['success']),
        totalDestinatarios: _int(j['total_destinatarios']),
        enviados: _int(j['enviados']),
        fallidos: _int(j['fallidos']),
        resultados: (j['resultados'] as List? ?? [])
            .map((e) =>
                ResultadoEnvioWhatsAppPadre.fromJson(e as Map<String, dynamic>))
            .toList(),
        message: j['message']?.toString() ?? fallbackMessage ?? '',
        visibleParaPadre: j['visible_para_padre'] == null
            ? null
            : _bool(j['visible_para_padre']),
      );
}

class CrearObservacionDto {
  final int matriculaId;
  final int? asignacionDocenteId;
  final int periodoAcademicoId;
  final int categoriaObservacionId;
  final NivelRelevancia nivelRelevancia;
  final String descripcion;
  final String? fechaOcurrencia;
  final int? plantillaId;
  final bool visibleParaPadre;
  final bool notificarWhatsapp;
  final List<int>? padreIds;
  final String? mensajeAdicionalWhatsapp;

  const CrearObservacionDto({
    required this.matriculaId,
    this.asignacionDocenteId,
    required this.periodoAcademicoId,
    required this.categoriaObservacionId,
    this.nivelRelevancia = NivelRelevancia.informativo,
    required this.descripcion,
    this.fechaOcurrencia,
    this.plantillaId,
    this.visibleParaPadre = false,
    this.notificarWhatsapp = false,
    this.padreIds,
    this.mensajeAdicionalWhatsapp,
  });

  Map<String, dynamic> toJson() => {
        'matricula_id': matriculaId,
        if (asignacionDocenteId != null)
          'asignacion_docente_id': asignacionDocenteId,
        'periodo_academico_id': periodoAcademicoId,
        'categoria_observacion_id': categoriaObservacionId,
        'nivel_relevancia': nivelRelevancia.valor,
        'descripcion': descripcion,
        if (fechaOcurrencia != null) 'fecha_ocurrencia': fechaOcurrencia,
        if (plantillaId != null) 'plantilla_id': plantillaId,
        'visible_para_padre': visibleParaPadre,
        'notificar_whatsapp': notificarWhatsapp,
        if (padreIds != null && padreIds!.isNotEmpty) 'padre_ids': padreIds,
        if (mensajeAdicionalWhatsapp != null &&
            mensajeAdicionalWhatsapp!.trim().isNotEmpty)
          'mensaje_adicional_whatsapp': mensajeAdicionalWhatsapp!.trim(),
      };
}
