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
import '../../../widgets/selector_hijos_layout.dart';

const _mesesLabel = {
  'enero': 'Enero', 'febrero': 'Febrero', 'marzo': 'Marzo', 'abril': 'Abril',
  'mayo': 'Mayo', 'junio': 'Junio', 'julio': 'Julio', 'agosto': 'Agosto',
  'septiembre': 'Septiembre', 'octubre': 'Octubre', 'noviembre': 'Noviembre',
  'diciembre': 'Diciembre',
};

/// Historial de mensualidades pagadas de un hijo: recibo digital
/// descargable y flujo de solicitud/descarga de factura.
class HistorialPagosScreen extends ConsumerWidget {
  const HistorialPagosScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final mensualidadesAsync =
        ref.watch(mensualidadesProvider(hijo.estudianteId));
    final solicitudMapAsync = ref.watch(solicitudesFacturaMapProvider);

    Future<void> refrescar() async {
      ref.invalidate(mensualidadesProvider(hijo.estudianteId));
      ref.invalidate(solicitudesFacturaProvider);
      await ref.read(mensualidadesProvider(hijo.estudianteId).future);
    }

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Historial de pagos',
                subtitulo: hijo.nombreCorto,
                trailingIcon: Icons.receipt_long_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: refrescar,
                  child: mensualidadesAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (error, _) => _ErrorState(
                      onRetry: () => ref.invalidate(
                        mensualidadesProvider(hijo.estudianteId),
                      ),
                    ),
                    data: (mensualidades) {
                      final pagadas = mensualidades
                          .where((m) => m.estado == 'pagado')
                          .toList()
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
                        0,
                        (s, m) => s + (m.montoPagado ?? m.montoFinal),
                      );

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                        children: [
                          _ResumenHistorial(
                            cantidad: pagadas.length,
                            total: totalPagado,
                          ),
                          const SizedBox(height: 16),
                          ...pagadas.map(
                            (m) => _FilaPago(
                              mensualidad: m,
                              solicitud: m.pagoId != null
                                  ? solicitudMap[m.pagoId]
                                  : null,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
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
    final p = SelectorHijosPalette.of(context);
    final accentColor = p.isDark ? p.accent : p.accentDark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          p.accent.withValues(alpha: p.isDark ? 0.12 : 0.06),
          p.cardBg,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: p.accent.withValues(alpha: p.isDark ? 0.32 : 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.32)
                : const Color(0xFF0288D1).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: p.isDark ? 0.20 : 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.receipt_long_rounded, color: accentColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bs ${total.toStringAsFixed(2)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    color: accentColor,
                  ),
                ),
                Text(
                  '$cantidad ${cantidad == 1 ? 'pago registrado' : 'pagos registrados'}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.subtitleColor,
                  ),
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
        backgroundColor: esError ? const Color(0xFFEF4444) : null,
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
      _mostrarMensaje(
        'Solicitud enviada. El administrador la procesará a la brevedad.',
      );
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
      try {
        final abierto = await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
        if (!abierto) {
          _mostrarMensaje('No se pudo abrir la factura', esError: true);
        }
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
    final p = SelectorHijosPalette.of(context);
    final m = widget.mensualidad;
    final mesLabel = _mesesLabel[m.mesCorrespondiente] ?? m.mesCorrespondiente;
    final monto = m.montoPagado ?? m.montoFinal;
    final esQR = m.qrEstado == 'pagado';
    const ok = Color(0xFF10B981);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: p.isDark
              ? Colors.white.withValues(alpha: 0.14)
              : p.accent.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.30)
                : const Color(0xFF0288D1).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ok.withValues(alpha: p.isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.check_circle_rounded, color: ok, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mensualidad $mesLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: p.titleColor,
                      ),
                    ),
                    Text(
                      m.fechaPago != null
                          ? _formatFecha(m.fechaPago!)
                          : 'Cuota ${m.numeroCuota}',
                      style: TextStyle(fontSize: 11.5, color: p.subtitleColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Bs ${monto.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: ok,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        esQR
                            ? Icons.qr_code_2_rounded
                            : Icons.account_balance_wallet_outlined,
                        size: 12,
                        color: p.subtitleColor,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        esQR ? 'QR' : 'Efectivo/Transf.',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: p.subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          if (m.tienePagoDescargable) ...[
            Divider(
              height: 22,
              color: p.isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : const Color(0xFFE3ECF5),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _descargandoRecibo ? null : _descargarRecibo,
                    icon: _descargandoRecibo
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.accent,
                            ),
                          )
                        : const Icon(Icons.article_outlined, size: 16),
                    label: const Text(
                      'Recibo',
                      style: TextStyle(fontSize: 12.5),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.isDark ? p.accent : p.accentDark,
                      side: BorderSide(
                        color: p.accent.withValues(alpha: 0.35),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BotonFactura(
                    solicitud: widget.solicitud,
                    solicitando: _solicitandoFactura,
                    abriendo: _abriendoFactura,
                    onSolicitar: _solicitarFactura,
                    onAbrir: _descargarFactura,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _formatFecha(DateTime f) {
    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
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
    final p = SelectorHijosPalette.of(context);
    if (solicitud == null) {
      return OutlinedButton.icon(
        onPressed: solicitando ? null : onSolicitar,
        icon: solicitando
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.accent,
                ),
              )
            : const Icon(Icons.request_page_outlined, size: 16),
        label: Text(
          solicitando ? 'Enviando...' : 'Pedir factura',
          style: const TextStyle(fontSize: 12.5),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: p.isDark ? p.accent : p.accentDark,
          side: BorderSide(color: p.accent.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10),
        ),
      );
    }

    if (solicitud!.estaPendiente) {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(
          Icons.access_time_rounded,
          size: 15,
          color: Color(0xFFF59E0B),
        ),
        label: const Text(
          'En proceso',
          style: TextStyle(fontSize: 12.5, color: Color(0xFFF59E0B)),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 10),
          side: const BorderSide(color: Color(0xFFF59E0B)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          disabledForegroundColor: const Color(0xFFF59E0B),
        ),
      );
    }

    return FilledButton.icon(
      onPressed: abriendo ? null : () => onAbrir(solicitud!.facturaUrl!),
      icon: abriendo
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.download_rounded, size: 16),
      label: const Text('Factura', style: TextStyle(fontSize: 12.5)),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF10B981),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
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
          child: const SelectorHijosStateCard(
            icon: Icons.calendar_month_outlined,
            mensaje:
                'Sin pagos registrados. Cuando realices tu primer pago aparecerá aquí.',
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
          child: SelectorHijosStateCard(
            icon: Icons.error_outline_rounded,
            mensaje: 'No pudimos cargar el historial de pagos.',
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}
