import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'pdf_viewer_screen.dart';
import 'image_viewer_screen.dart';

const _extensionesOffice = ['.doc', '.docx', '.ppt', '.pptx', '.xls', '.xlsx'];

bool _esImagenPor(String? tipoNombre, String? mime, String url) {
  final t = (tipoNombre ?? '').toLowerCase();
  final m = (mime ?? '').toLowerCase();
  return t.contains('imagen') || t.contains('foto') || m.startsWith('image/');
}

bool _esPdfPor(String? tipoNombre, String? mime, String url) {
  final t = (tipoNombre ?? '').toLowerCase();
  final m = (mime ?? '').toLowerCase();
  return t.contains('pdf') || m.contains('pdf') || url.toLowerCase().endsWith('.pdf');
}

bool _esOfficePor(String? tipoNombre, String? mime, String url) {
  final t = (tipoNombre ?? '').toLowerCase();
  final m = (mime ?? '').toLowerCase();
  final u = url.toLowerCase();
  if (t.contains('word') || t.contains('excel') || t.contains('powerpoint') || t.contains('presentaci')) return true;
  if (m.contains('officedocument') || m.contains('msword') || m.contains('ms-excel') || m.contains('ms-powerpoint')) return true;
  return _extensionesOffice.any((ext) => u.endsWith(ext));
}

/// Abre un material según su tipo, usando siempre un visor dentro de la
/// app cuando es posible:
/// - Imagen → visor fullscreen nativo con zoom.
/// - PDF → visor de PDF nativo (Syncfusion), evita la pantalla negra
///   del WebView del sistema.
/// - Word / Excel / PowerPoint → el navegador embebido no los renderiza
///   directamente, así que se envuelven con el visor de Google Docs
///   (docs.google.com/gview) dentro del mismo WebView in-app.
/// - Cualquier otro caso (video, enlaces externos, etc.) → WebView in-app
///   normal, que sí maneja video HTML5 y páginas como YouTube.
Future<void> abrirMaterial(
    BuildContext context, {
      required String url,
      required String titulo,
      String? tipoNombre,
      String? tipoMime,
    }) async {
  if (_esImagenPor(tipoNombre, tipoMime, url)) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ImageViewerScreen(url: url, titulo: titulo)),
    );
    return;
  }

  if (_esPdfPor(tipoNombre, tipoMime, url)) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PdfViewerScreen(url: url, titulo: titulo)),
    );
    return;
  }

  String urlFinal = url;
  if (_esOfficePor(tipoNombre, tipoMime, url)) {
    final encoded = Uri.encodeComponent(url);
    urlFinal = 'https://docs.google.com/gview?embedded=true&url=$encoded';
  }

  final uri = Uri.tryParse(urlFinal);
  if (uri == null || !await launchUrl(uri, mode: LaunchMode.inAppWebView)) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el material.')),
      );
    }
  }
}