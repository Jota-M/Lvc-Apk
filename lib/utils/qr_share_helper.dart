import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Comparte (o guarda, según lo que elija el usuario en el sheet nativo)
/// la imagen del QR de pago.
///
/// [imagenQrBase64] es el string base64 que ya viene en el modelo (`qr.imagenQr`).
/// [nombreArchivo] sin extensión, ej: "qr_mensualidad_octubre".
/// [context] se usa solo para anclar el popover en iPad / evitar el crash
/// de "sharePositionOrigin argument must be set" en iOS 26.
Future<void> compartirQrPago({
  required BuildContext context,
  required String imagenQrBase64,
  required String nombreArchivo,
}) async {
  final bytes = base64Decode(imagenQrBase64);

  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$nombreArchivo.png');
  await file.writeAsBytes(bytes, flush: true);

  // Origen del popover: centro de la pantalla si no podemos calcular
  // la posición real del widget que disparó la acción.
  Rect origin = Rect.fromLTWH(0, 0, 1, 1);
  if (context.mounted) {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null) {
      origin = box.localToGlobal(Offset.zero) & box.size;
    }
  }

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'image/png')],
      text: 'QR de pago - LVC',
      sharePositionOrigin: origin,
    ),
  );
}