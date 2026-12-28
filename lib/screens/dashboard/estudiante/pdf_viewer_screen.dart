import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'widgets/estudiante_module_ui.dart';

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
    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SafeArea(
        child: Column(
          children: [
            PadreModuleTopBar(
              titulo: widget.titulo,
              subtitulo: 'Visor PDF',
              actions: [
                if (_totalPaginas > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: EstudianteBadgePill(
                      label: '$_paginaActual/$_totalPaginas',
                    ),
                  ),
              ],
            ),
            Expanded(
              child: _error
                  ? const SelectorHijosStateCard(
                      icon: Icons.picture_as_pdf_outlined,
                      mensaje: 'No se pudo cargar este PDF.',
                    )
                  : SfPdfViewer.network(
                      widget.url,
                      onDocumentLoadFailed: (details) =>
                          setState(() => _error = true),
                      onDocumentLoaded: (details) => setState(
                        () => _totalPaginas = details.document.pages.count,
                      ),
                      onPageChanged: (details) =>
                          setState(() => _paginaActual = details.newPageNumber),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
