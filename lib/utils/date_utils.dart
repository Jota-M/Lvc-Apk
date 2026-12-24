// lib/utils/date_utils.dart

/// Utilidades centralizadas para el manejo de fechas y horas en Bolivia.
/// Toda la plataforma educativa opera en la zona horaria America/La_Paz (UTC-4).
///
/// Esto previene problemas de desfase horario cuando el dispositivo o emulador
/// opera en UTC u otra zona horaria.
class DateUtilsBolivia {
  DateUtilsBolivia._();

  static const Duration boliviaOffset = Duration(hours: -4);

  static const List<String> meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  static const List<String> mesesCorto = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  static const List<String> diasSemana = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];

  /// Retorna la fecha y hora actual garantizada en la zona horaria de Bolivia (UTC-4),
  /// independientemente de la zona horaria del emulador o dispositivo físico.
  static DateTime now() {
    final utc = DateTime.now().toUtc();
    return utc.add(boliviaOffset);
  }

  /// Retorna la fecha de hoy en formato estándar "YYYY-MM-DD" en hora boliviana.
  static String hoyIso() {
    final n = now();
    final y = n.year.toString().padLeft(4, '0');
    final m = n.month.toString().padLeft(2, '0');
    final d = n.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Convierte cualquier valor (String ISO, DateTime, etc.) a hora de Bolivia (UTC-4).
  static DateTime? parseToBolivia(dynamic val) {
    if (val == null) return null;

    if (val is DateTime) {
      if (val.isUtc) {
        return val.add(boliviaOffset);
      }
      // Si ya es local pero el dispositivo está en otra zona (ej. UTC)
      final utc = val.toUtc();
      return utc.add(boliviaOffset);
    }

    if (val is String) {
      final trimmed = val.trim();
      if (trimmed.isEmpty) return null;

      // Si es formato solo fecha "YYYY-MM-DD"
      if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
        final parts = trimmed.split('-');
        return DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
          12,
          0,
          0,
        );
      }

      final parsed = DateTime.tryParse(trimmed);
      if (parsed == null) return null;

      // Si la cadena trae indicación explícita de UTC ('Z') o de offset
      if (trimmed.endsWith('Z') ||
          trimmed.contains('+') ||
          RegExp(r'T.*\d{2}-\d{2}(:\d{2})?$').hasMatch(trimmed)) {
        return parsed.toUtc().add(boliviaOffset);
      }

      // Si el backend envió fecha naive sin Z (ya en hora Bolivia)
      return parsed;
    }

    return null;
  }

  /// Formatea la hora en formato 24h: "14:30"
  static String formatHora(dynamic val, [String fallback = '--:--']) {
    final dt = parseToBolivia(val);
    if (dt == null) return fallback;
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Formatea una fecha corta: "19 oct 2026"
  static String formatFechaCorta(dynamic val, [String fallback = '-']) {
    final dt = parseToBolivia(val);
    if (dt == null) return fallback;
    return '${dt.day} ${mesesCorto[dt.month - 1]} ${dt.year}';
  }

  /// Formatea una fecha larga: "Lunes 19 de octubre de 2026"
  static String formatFechaLarga(dynamic val, [String fallback = '-']) {
    final dt = parseToBolivia(val);
    if (dt == null) return fallback;
    final diaNombre = diasSemana[dt.weekday - 1];
    final mesNombre = meses[dt.month - 1];
    final diaCapitalizado =
        '${diaNombre[0].toUpperCase()}${diaNombre.substring(1)}';
    return '$diaCapitalizado ${dt.day} de $mesNombre de ${dt.year}';
  }

  /// Formatea fecha y hora combinadas: "19 oct 2026, 14:30"
  static String formatFechaHora(dynamic val, [String fallback = '-']) {
    final dt = parseToBolivia(val);
    if (dt == null) return fallback;
    final hora =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return '${dt.day} ${mesesCorto[dt.month - 1]} ${dt.year}, $hora';
  }

  /// Calcula el tiempo transcurrido relativo: "Hace 5 min", "Hace 2 h", "Ayer", etc.
  static String tiempoRelativo(dynamic val, [String fallback = '-']) {
    final dt = parseToBolivia(val);
    if (dt == null) return fallback;
    final actual = now();
    final diff = actual.difference(dt);

    if (diff.isNegative) return 'En el futuro';
    if (diff.inSeconds < 60) return 'Hace un momento';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
    return formatFechaCorta(dt);
  }
}
