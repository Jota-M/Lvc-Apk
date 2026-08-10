import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

/// Visor de PDF 100% dentro de la app. El WebView del sistema (Android
/// System WebView / Chrome Custom Tabs) NO renderiza PDFs nativamente —
/// por eso daba pantalla negra. Este widget descarga y renderiza el PDF
/// directamente con Flutter, sin depender del navegador del dispositivo.
class PdfViewerScreen extends StatefulWidget {
  const PdfViewerScreen({super.key, required this.url, required this.titulo});

  final String url;
  final String titulo;

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  bool _error = false;
  int _paginaActual = 1;
  int _totalPaginas = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo, overflow: TextOverflow.ellipsis),
        actions: [
          if (_totalPaginas > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text('$_paginaActual/$_totalPaginas', style: const TextStyle(fontSize: 13))),
            ),
        ],
      ),
      body: _error
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.picture_as_pdf_outlined, size: 44, color: Colors.grey),
              const SizedBox(height: 12),
              const Text('No se pudo cargar este PDF.', textAlign: TextAlign.center),
            ],
          ),
        ),
      )
          : SfPdfViewer.network(
        widget.url,
        onDocumentLoadFailed: (details) => setState(() => _error = true),
        onDocumentLoaded: (details) => setState(() => _totalPaginas = details.document.pages.count),
        onPageChanged: (details) => setState(() => _paginaActual = details.newPageNumber),
      ),
    );
  }
}