import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Comparte bytes de un archivo (recibo de pago, factura descargada,
/// etc.) por el sheet nativo de compartir — WhatsApp, Drive, etc.
Future<void> compartirArchivo({
  required BuildContext context,
  required List<int> bytes,
  required String nombreArchivo,
  String extension = 'pdf',
  String mimeType = 'application/pdf',
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$nombreArchivo.$extension');
  await file.writeAsBytes(bytes, flush: true);

  // Origen del popover: centro de la pantalla si no podemos calcular
  // la posición real del widget que disparó la acción (necesario para
  // iPad / evitar el crash de "sharePositionOrigin" en iOS 26).
  Rect origin = Rect.fromLTWH(0, 0, 1, 1);
  if (context.mounted) {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null) {
      origin = box.localToGlobal(Offset.zero) & box.size;
    }
  }

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: mimeType)],
      text: 'LVC - $nombreArchivo',
      sharePositionOrigin: origin,
    ),
  );
}

/// Guarda bytes directo en el almacenamiento del dispositivo, dejando
/// que el usuario elija carpeta (Descargas, Documentos, etc.) desde el
/// picker nativo. A diferencia de [compartirArchivo], esto NO abre el
/// sheet de compartir — el archivo queda guardado en el dispositivo.
///
/// Devuelve `true` si se guardó, `false` si el usuario canceló el picker.
Future<bool> guardarArchivoEnDispositivo({
  required List<int> bytes,
  required String nombreArchivo,
  String extension = 'pdf',
}) async {
  final bytesData = Uint8List.fromList(bytes);

  final savedUri = await FilePicker.saveFile(
    dialogTitle: 'Guardar $nombreArchivo',
    fileName: '$nombreArchivo.$extension',
    bytes: bytesData,
  );

  if (savedUri == null) return false;

  // En Android/iOS, file_picker ya escribe los bytes al guardar (se le
  // pasa `bytes` arriba). En desktop (Windows/macOS/Linux) solo devuelve
  // la ruta elegida por el usuario y hay que escribir el archivo nosotros.
  if ((Platform.isWindows || Platform.isLinux || Platform.isMacOS) &&
      savedUri.scheme == 'file') {
    final file = File.fromUri(savedUri);
    if (!(await file.exists()) || (await file.length()) == 0) {
      await file.writeAsBytes(bytesData, flush: true);
    }
  }
  return true;
}

/// Punto de entrada recomendado para las pantallas: muestra una hoja
/// con las dos formas de "bajar" un archivo — guardarlo directo en el
/// dispositivo, o compartirlo — y da el feedback correspondiente.
Future<void> mostrarOpcionesDescarga({
  required BuildContext context,
  required List<int> bytes,
  required String nombreArchivo,
  String extension = 'pdf',
  String mimeType = 'application/pdf',
}) async {
  final opcion = await showModalBottomSheet<String>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.download_rounded),
            title: const Text('Guardar en el dispositivo'),
            onTap: () => Navigator.of(ctx).pop('guardar'),
          ),
          ListTile(
            leading: const Icon(Icons.ios_share_rounded),
            title: const Text('Compartir'),
            onTap: () => Navigator.of(ctx).pop('compartir'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (opcion == null || !context.mounted) return;

  if (opcion == 'guardar') {
    final guardado = await guardarArchivoEnDispositivo(
      bytes: bytes,
      nombreArchivo: nombreArchivo,
      extension: extension,
    );
    if (context.mounted && guardado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Archivo guardado en el dispositivo')),
      );
    }
  } else {
    await compartirArchivo(
      context: context,
      bytes: bytes,
      nombreArchivo: nombreArchivo,
      extension: extension,
      mimeType: mimeType,
    );
  }
}