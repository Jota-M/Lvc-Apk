import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/hijo.dart';
import '../../../models/mensualidad.dart';
import '../../../models/solicitud_factura.dart';
import '../../../providers/mensualidades_provider.dart';
import '../../../providers/solicitudes_factura_provider.dart';
import '../../../services/padre_pagos_service.dart';
import '../../../utils/pdf_share_helper.dart';

const _mesesLabel = {
  'enero': 'Enero', 'febrero': 'Febrero', 'marzo': 'Marzo', 'abril': 'Abril',
  'mayo': 'Mayo', 'junio': 'Junio', 'julio': 'Julio', 'agosto': 'Agosto',
  'septiembre': 'Septiembre', 'octubre': 'Octubre', 'noviembre': 'Noviembre',
  'diciembre': 'Diciembre',
};

/// Historial de mensualidades pagadas de un hijo: recibo digital
/// descargable y flujo de solicitud/descarga de factura. Calcado del
/// flujo de `padre/financiero/historial` en la web de referencia,
/// consumiendo los mismos endpoints (`/padre-p/solicitudes-factura`,
/// `/padre-p/pago/:id/solicitar-factura`, `/padre-p/pago/:id/recibo-pdf`).
class HistorialPagosScreen extends ConsumerWidget {
  const HistorialPagosScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mensualidadesAsync = ref.watch(mensualidadesProvider(hijo.estudianteId));
    final solicitudMapAsync = ref.watch(solicitudesFacturaMapProvider);

    Future<void> refrescar() async {
      ref.invalidate(mensualidadesProvider(hijo.estudianteId));
      ref.invalidate(solicitudesFacturaProvider);
      await ref.read(mensualidadesProvider(hijo.estudianteId).future);
    }

    return Scaffold(
      appBar: AppBar(title: Text('Historial · ${hijo.nombreCompleto}')),
      body: RefreshIndicator(
        onRefresh: refrescar,
        child: mensualidadesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorState(
            onRetry: () => ref.invalidate(mensualidadesProvider(hijo.estudianteId)),
          ),
          data: (mensualidades) {
            final pagadas = mensualidades.where((m) => m.estado == 'pagado').toList()
              ..sort((a, b) => (b.fechaPago ?? b.fechaVencimiento)
                  .compareTo(a.fechaPago ?? a.fechaVencimiento));

            if (pagadas.isEmpty) {
              return const _EmptyState();
            }

            final solicitudMap = solicitudMapAsync.maybeWhen(
              data: (m) => m,
              orElse: () => const <int, SolicitudFactura>{},
            );

            final totalPagado = pagadas.fold<double>(
              0, (s, m) => s + (m.montoPagado ?? m.montoFinal),
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _ResumenHistorial(cantidad: pagadas.length, total: totalPagado),
                const SizedBox(height: 16),
                ...pagadas.map((m) => _FilaPago(
                  mensualidad: m,
                  solicitud: m.pagoId != null ? solicitudMap[m.pagoId] : null,
                )),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ResumenHistorial extends StatelessWidget {
  const _ResumenHistorial({required this.cantidad, required this.total});

  final int cantidad;
  final double total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.receipt_long_rounded, color: primary, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bs ${total.toStringAsFixed(2)}',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: primary),
                ),
                Text(
                  '$cantidad ${cantidad == 1 ? 'pago registrado' : 'pagos registrados'}',
                  style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaPago extends StatefulWidget {
  const _FilaPago({required this.mensualidad, this.solicitud});

  final Mensualidad mensualidad;
  final SolicitudFactura? solicitud;

  @override
  State<_FilaPago> createState() => _FilaPagoState();
}

class _FilaPagoState extends State<_FilaPago> {
  bool _descargandoRecibo = false;
  bool _solicitandoFactura = false;
  bool _abriendoFactura = false;

  void _mostrarMensaje(String msg, {bool esError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: esError ? Colors.redAccent : null,
      ),
    );
  }

  Future<void> _descargarRecibo() async {
    final pagoId = widget.mensualidad.pagoId;
    if (pagoId == null) return;
    setState(() => _descargandoRecibo = true);
    try {
      final bytes = await PadrePagosService.descargarReciboPdf(pagoId);
      if (!mounted) return;
      final mes = widget.mensualidad.mesCorrespondiente;
      await mostrarOpcionesDescarga(
        context: context,
        bytes: bytes,
        nombreArchivo: 'recibo_mensualidad_$mes',
        extension: 'pdf',
        mimeType: 'application/pdf',
      );
    } catch (_) {
      _mostrarMensaje('No se pudo descargar el comprobante', esError: true);
    } finally {
      if (mounted) setState(() => _descargandoRecibo = false);
    }
  }

  Future<void> _solicitarFactura() async {
    final pagoId = widget.mensualidad.pagoId;
    if (pagoId == null) return;
    setState(() => _solicitandoFactura = true);
    try {
      await PadrePagosService.solicitarFactura(pagoId);
      if (!mounted) return;
      _mostrarMensaje('Solicitud enviada. El administrador la procesará a la brevedad.');
      // ignore: use_build_context_synchronously
      ProviderScope.containerOf(context).invalidate(solicitudesFacturaProvider);
    } catch (_) {
      _mostrarMensaje('No se pudo enviar la solicitud', esError: true);
    } finally {
      if (mounted) setState(() => _solicitandoFactura = false);
    }
  }

  Future<void> _descargarFactura(String url) async {
    setState(() => _abriendoFactura = true);
    try {
      final ext = _extensionDeUrl(url);
      final bytes = await PadrePagosService.descargarArchivoExterno(url);
      if (!mounted) return;
      final mes = widget.mensualidad.mesCorrespondiente;
      await mostrarOpcionesDescarga(
        context: context,
        bytes: bytes,
        nombreArchivo: 'factura_mensualidad_$mes',
        extension: ext,
        mimeType: _mimeDeExtension(ext),
      );
    } catch (_) {
      // No se pudo bajar directo (ej. sin conexión al host externo) —
      // al menos la abrimos en el navegador como respaldo.
      try {
        final abierto = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        if (!abierto) _mostrarMensaje('No se pudo abrir la factura', esError: true);
      } catch (_) {
        _mostrarMensaje('No se pudo abrir la factura', esError: true);
      }
    } finally {
      if (mounted) setState(() => _abriendoFactura = false);
    }
  }

  static String _extensionDeUrl(String url) {
    final limpio = url.split('?').first;
    final partes = limpio.split('.');
    if (partes.length < 2) return 'pdf';
    final ext = partes.last.toLowerCase();
    const validas = {'pdf', 'jpg', 'jpeg', 'png', 'webp'};
    return validas.contains(ext) ? ext : 'pdf';
  }

  static String _mimeDeExtension(String ext) => switch (ext) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'application/pdf',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final m = widget.mensualidad;
    final mesLabel = _mesesLabel[m.mesCorrespondiente] ?? m.mesCorrespondiente;
    final monto = m.montoPagado ?? m.montoFinal;
    final esQR = m.qrEstado == 'pagado';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: isDark ? 0.18 : 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mensualidad $mesLabel',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      Text(
                        m.fechaPago != null ? _formatFecha(m.fechaPago!) : 'Cuota ${m.numeroCuota}',
                        style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Bs ${monto.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Colors.green)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(esQR ? Icons.qr_code_2_rounded : Icons.account_balance_wallet_outlined,
                            size: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                        const SizedBox(width: 3),
                        Text(esQR ? 'QR' : 'Efectivo/Transf.',
                            style: TextStyle(fontSize: 10.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.55))),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            if (m.tienePagoDescargable) ...[
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _descargandoRecibo ? null : _descargarRecibo,
                      icon: _descargandoRecibo
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.article_outlined, size: 16),
                      label: const Text('Recibo', style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _BotonFactura(
                    solicitud: widget.solicitud,
                    solicitando: _solicitandoFactura,
                    abriendo: _abriendoFactura,
                    onSolicitar: _solicitarFactura,
                    onAbrir: _descargarFactura,
                  )),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatFecha(DateTime f) {
    const meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return '${f.day} ${meses[f.month - 1]} ${f.year}';
  }
}

class _BotonFactura extends StatelessWidget {
  const _BotonFactura({
    required this.solicitud,
    required this.solicitando,
    required this.abriendo,
    required this.onSolicitar,
    required this.onAbrir,
  });

  final SolicitudFactura? solicitud;
  final bool solicitando;
  final bool abriendo;
  final VoidCallback onSolicitar;
  final void Function(String url) onAbrir;

  @override
  Widget build(BuildContext context) {
    if (solicitud == null) {
      return OutlinedButton.icon(
        onPressed: solicitando ? null : onSolicitar,
        icon: solicitando
            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.request_page_outlined, size: 16),
        label: Text(solicitando ? 'Enviando...' : 'Pedir factura', style: const TextStyle(fontSize: 12.5)),
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
      );
    }

    if (solicitud!.estaPendiente) {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.access_time_rounded, size: 15, color: Colors.orange),
        label: const Text('En proceso', style: TextStyle(fontSize: 12.5, color: Colors.orange)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 10),
          side: const BorderSide(color: Colors.orange),
          disabledForegroundColor: Colors.orange,
        ),
      );
    }

    return FilledButton.icon(
      onPressed: abriendo ? null : () => onAbrir(solicitud!.facturaUrl!),
      icon: abriendo
          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : const Icon(Icons.download_rounded, size: 16),
      label: const Text('Factura', style: TextStyle(fontSize: 12.5)),
      style: FilledButton.styleFrom(
        backgroundColor: Colors.green,
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_month_outlined, size: 44, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Sin pagos registrados', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  SizedBox(height: 4),
                  Text(
                    'Cuando realices tu primer pago aparecerá aquí.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 40, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  const Text('No pudimos cargar el historial.', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}