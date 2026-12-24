// lib/screens/dashboard/docente/estudiantes/estudiante_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../models/mis_estudiantes_docente.dart';
import '../../../../providers/mis_estudiantes_docente_provider.dart';

class EstudianteDetalleScreen extends ConsumerStatefulWidget {
  const EstudianteDetalleScreen({
    super.key,
    required this.estudianteId,
    this.initialNombre,
  });

  final int estudianteId;
  final String? initialNombre;

  @override
  ConsumerState<EstudianteDetalleScreen> createState() =>
      _EstudianteDetalleScreenState();
}

class _EstudianteDetalleScreenState
    extends ConsumerState<EstudianteDetalleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _launchCall(BuildContext context, String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$clean');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await Clipboard.setData(ClipboardData(text: phone));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Teléfono copiado al portapapeles: $phone')),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: phone));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Teléfono copiado al portapapeles: $phone')),
        );
      }
    }
  }

  Future<void> _launchWhatsApp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final number = clean.length == 8 ? '591$clean' : clean;
    final uri = Uri.parse('https://wa.me/$number');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _launchEmail(BuildContext context, String email) async {
    final uri = Uri.parse('mailto:$email');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await Clipboard.setData(ClipboardData(text: email));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Email copiado al portapapeles: $email')),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: email));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Email copiado al portapapeles: $email')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);

    final detalleAsync =
        ref.watch(estudianteDetalleDocenteProvider(widget.estudianteId));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialNombre ?? 'Detalle del Estudiante',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Recargar información',
            onPressed: () => ref.invalidate(
                estudianteDetalleDocenteProvider(widget.estudianteId)),
          ),
        ],
      ),
      body: detalleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_off_rounded,
                    size: 54, color: theme.colorScheme.error),
                const SizedBox(height: 12),
                Text(
                  'No se pudo cargar la información del estudiante',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  '$err',
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(
                      estudianteDetalleDocenteProvider(widget.estudianteId)),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
        data: (estudiante) {
          return NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(
                child: _PerfilHeader(
                  estudiante: estudiante,
                  accent: accent,
                  isDark: isDark,
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  TabBar(
                    controller: _tabController,
                    indicatorColor: accent,
                    indicatorWeight: 3,
                    labelColor: accent,
                    unselectedLabelColor: theme.colorScheme.onSurface
                        .withValues(alpha: 0.6),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    tabs: [
                      const Tab(
                        icon: Icon(Icons.badge_outlined, size: 20),
                        text: 'Datos Personales',
                      ),
                      Tab(
                        icon: const Icon(Icons.family_restroom_rounded, size: 20),
                        text: 'Tutores (${estudiante.tutores.length})',
                      ),
                    ],
                  ),
                  theme.scaffoldBackgroundColor,
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                // ── TAB 1: Información Personal y Contacto ─────────────────
                _TabInformacionPersonal(
                  estudiante: estudiante,
                  accent: accent,
                  isDark: isDark,
                  onCall: (phone) => _launchCall(context, phone),
                  onEmail: (email) => _launchEmail(context, email),
                ),

                // ── TAB 2: Tutores y Familia ────────────────────────────────
                _TabTutores(
                  tutores: estudiante.tutores,
                  accent: accent,
                  isDark: isDark,
                  onCall: (phone) => _launchCall(context, phone),
                  onWhatsApp: _launchWhatsApp,
                  onEmail: (email) => _launchEmail(context, email),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PerfilHeader extends StatelessWidget {
  const _PerfilHeader({
    required this.estudiante,
    required this.accent,
    required this.isDark,
  });

  final EstudianteDetalleDocente estudiante;
  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Banner decorativo superior con degradado
          Container(
            height: 75,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              gradient: LinearGradient(
                colors: isDark
                    ? const [Color(0xFFFACC15), Color(0xFFD97706)]
                    : const [Color(0xFF0288D1), Color(0xFF01579B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // Avatar sobrepuesto al banner y nombre
          Transform.translate(
            offset: const Offset(0, -38),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Hero(
                    tag: 'estudiante_avatar_${estudiante.id}',
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF1E293B)
                              : Colors.white,
                          width: 4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: accent.withValues(alpha: 0.25),
                        backgroundImage: estudiante.fotoUrl != null &&
                                estudiante.fotoUrl!.isNotEmpty
                            ? NetworkImage(estudiante.fotoUrl!)
                            : null,
                        child: (estudiante.fotoUrl == null ||
                                estudiante.fotoUrl!.isEmpty)
                            ? Text(
                                estudiante.iniciales,
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 26,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    estudiante.nombreCompleto,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 19,
                      letterSpacing: -0.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: accent.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          estudiante.codigo,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: accent,
                          ),
                        ),
                      ),
                      if (estudiante.rude != null &&
                          estudiante.rude!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'RUDE: ${estudiante.rude}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: estudiante.activo
                              ? const Color(0xFF10B981).withValues(alpha: 0.15)
                              : Colors.grey.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: estudiante.activo
                                ? const Color(0xFF10B981).withValues(alpha: 0.3)
                                : Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              estudiante.activo
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              size: 13,
                              color: estudiante.activo
                                  ? const Color(0xFF10B981)
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              estudiante.activo ? 'Activo' : 'Inactivo',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: estudiante.activo
                                    ? const Color(0xFF10B981)
                                    : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabInformacionPersonal extends StatelessWidget {
  const _TabInformacionPersonal({
    required this.estudiante,
    required this.accent,
    required this.isDark,
    required this.onCall,
    required this.onEmail,
  });

  final EstudianteDetalleDocente estudiante;
  final Color accent;
  final bool isDark;
  final ValueChanged<String> onCall;
  final ValueChanged<String> onEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // ── Alerta Contacto de Emergencia si existe ─────────────────────────
        if (estudiante.contactoEmergencia != null &&
            estudiante.contactoEmergencia!.trim().isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.amber.shade700, width: 1.2),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 28, color: Colors.amber.shade800),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Contacto de Emergencia',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: Colors.amber.shade900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        estudiante.contactoEmergencia!,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.amber.shade200 : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // ── Alerta Discapacidad si existe ───────────────────────────────────
        if (estudiante.tieneDiscapacidad) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue.shade600, width: 1.2),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.accessible_forward_rounded,
                    size: 28, color: Colors.blue.shade700),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Información Inclusiva / Discapacidad',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Colors.blue.shade800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        estudiante.tipoDiscapacidad != null &&
                                estudiante.tipoDiscapacidad!.isNotEmpty
                            ? estudiante.tipoDiscapacidad!
                            : 'Cuenta con registro de necesidades especiales.',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.blue.shade200 : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // ── Card 1: Datos Personales ────────────────────────────────────────
        _InfoCard(
          title: 'Datos Personales',
          icon: Icons.person_pin_rounded,
          accent: accent,
          isDark: isDark,
          children: [
            _InfoRow(
              icon: Icons.cake_outlined,
              label: 'Fecha de Nacimiento',
              value: estudiante.fechaNacimiento != null
                  ? '${estudiante.fechaNacimiento} (${estudiante.edadTexto})'
                  : 'No especificado',
            ),
            _InfoRow(
              icon: Icons.badge_outlined,
              label: 'Cédula de Identidad (CI)',
              value: estudiante.ci ?? 'No especificado',
            ),
            _InfoRow(
              icon: Icons.male_rounded,
              label: 'Género',
              value: estudiante.genero != null
                  ? (estudiante.genero == 'masculino'
                      ? 'Masculino'
                      : (estudiante.genero == 'femenino'
                          ? 'Femenino'
                          : estudiante.genero!))
                  : 'No especificado',
            ),
            _InfoRow(
              icon: Icons.location_city_rounded,
              label: 'Lugar de Nacimiento',
              value: estudiante.lugarNacimiento ?? 'No especificado',
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ── Card 2: Contacto y Domicilio ────────────────────────────────────
        _InfoCard(
          title: 'Contacto y Domicilio',
          icon: Icons.home_work_outlined,
          accent: accent,
          isDark: isDark,
          children: [
            _InfoRow(
              icon: Icons.place_outlined,
              label: 'Dirección de Domicilio',
              value: estudiante.direccion ?? 'No especificado',
            ),
            _InfoRow(
              icon: Icons.map_outlined,
              label: 'Zona / Ciudad',
              value: [estudiante.zona, estudiante.ciudad]
                  .where((e) => e != null && e.isNotEmpty)
                  .join(', ')
                  .trim()
                  .isEmpty
                  ? 'No especificado'
                  : [estudiante.zona, estudiante.ciudad]
                      .where((e) => e != null && e.isNotEmpty)
                      .join(', '),
            ),
            _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Teléfono',
              value: estudiante.telefono ?? 'No especificado',
              trailing: (estudiante.telefono != null &&
                      estudiante.telefono!.isNotEmpty)
                  ? IconButton(
                      icon: Icon(Icons.call_rounded, color: accent, size: 20),
                      tooltip: 'Llamar al estudiante',
                      onPressed: () => onCall(estudiante.telefono!),
                    )
                  : null,
            ),
            _InfoRow(
              icon: Icons.email_outlined,
              label: 'Correo Electrónico',
              value: estudiante.email ?? 'No especificado',
              trailing:
                  (estudiante.email != null && estudiante.email!.isNotEmpty)
                      ? IconButton(
                          icon: Icon(Icons.email_rounded,
                              color: accent, size: 20),
                          tooltip: 'Enviar email',
                          onPressed: () => onEmail(estudiante.email!),
                        )
                      : null,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ── Card 3: Observaciones si existen ────────────────────────────────
        if (estudiante.observaciones != null &&
            estudiante.observaciones!.trim().isNotEmpty) ...[
          _InfoCard(
            title: 'Observaciones Generales',
            icon: Icons.notes_rounded,
            accent: accent,
            isDark: isDark,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  estudiante.observaciones!,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _TabTutores extends StatelessWidget {
  const _TabTutores({
    required this.tutores,
    required this.accent,
    required this.isDark,
    required this.onCall,
    required this.onWhatsApp,
    required this.onEmail,
  });

  final List<TutorEstudiante> tutores;
  final Color accent;
  final bool isDark;
  final ValueChanged<String> onCall;
  final ValueChanged<String> onWhatsApp;
  final ValueChanged<String> onEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (tutores.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.family_restroom_rounded,
                  size: 56,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
              const SizedBox(height: 12),
              const Text(
                'Sin tutores registrados',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                'Este estudiante aún no tiene familiares o tutores registrados en el sistema.',
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Icon(Icons.shield_outlined, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(
                'DATOS DE TUTORES (SOLO CONSULTA)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        ...tutores.map((tutor) => _TutorCard(
              tutor: tutor,
              accent: accent,
              isDark: isDark,
              onCall: onCall,
              onWhatsApp: onWhatsApp,
              onEmail: onEmail,
            )),
      ],
    );
  }
}

class _TutorCard extends StatelessWidget {
  const _TutorCard({
    required this.tutor,
    required this.accent,
    required this.isDark,
    required this.onCall,
    required this.onWhatsApp,
    required this.onEmail,
  });

  final TutorEstudiante tutor;
  final Color accent;
  final bool isDark;
  final ValueChanged<String> onCall;
  final ValueChanged<String> onWhatsApp;
  final ValueChanged<String> onEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phoneToContact = tutor.celular ?? tutor.telefono;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.035) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: tutor.esTutorPrincipal
              ? accent.withValues(alpha: 0.4)
              : theme.dividerColor.withValues(alpha: 0.16),
          width: tutor.esTutorPrincipal ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Avatar + Nombre + Badges (Principal, Parentesco)
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: tutor.esTutorPrincipal
                    ? accent.withValues(alpha: 0.22)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.black.withValues(alpha: 0.07)),
                child: Text(
                  tutor.iniciales,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: tutor.esTutorPrincipal ? accent : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tutor.nombreCompleto,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (tutor.esTutorPrincipal)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.star_rounded,
                                    size: 13, color: accent),
                                const SizedBox(width: 3),
                                Text(
                                  'Tutor Principal',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (tutor.parentesco != null &&
                            tutor.parentesco!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tutor.parentesco!.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: theme.dividerColor.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 12),

          // Filas de Datos del Tutor
          _InfoRow(
            icon: Icons.badge_outlined,
            label: 'Cédula de Identidad',
            value: tutor.ci ?? 'No especificado',
          ),
          _InfoRow(
            icon: Icons.phone_android_rounded,
            label: 'Teléfono / Celular',
            value: [tutor.telefono, tutor.celular]
                .where((e) => e != null && e.isNotEmpty)
                .join(' / ')
                .trim()
                .isEmpty
                ? 'No especificado'
                : [tutor.telefono, tutor.celular]
                    .where((e) => e != null && e.isNotEmpty)
                    .join(' / '),
            trailing: phoneToContact != null && phoneToContact.isNotEmpty
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.call_rounded,
                            size: 19, color: Color(0xFF10B981)),
                        tooltip: 'Llamar',
                        onPressed: () => onCall(phoneToContact),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            size: 19, color: Color(0xFF25D366)),
                        tooltip: 'WhatsApp',
                        onPressed: () => onWhatsApp(phoneToContact),
                      ),
                    ],
                  )
                : null,
          ),
          if (tutor.email != null && tutor.email!.isNotEmpty)
            _InfoRow(
              icon: Icons.email_outlined,
              label: 'Correo Electrónico',
              value: tutor.email!,
              trailing: IconButton(
                icon: Icon(Icons.mail_rounded, size: 19, color: accent),
                tooltip: 'Enviar email',
                onPressed: () => onEmail(tutor.email!),
              ),
            ),
          if (tutor.ocupacion != null && tutor.ocupacion!.isNotEmpty)
            _InfoRow(
              icon: Icons.work_outline_rounded,
              label: 'Ocupación',
              value: tutor.ocupacion!,
            ),
          if (tutor.lugarTrabajo != null && tutor.lugarTrabajo!.isNotEmpty)
            _InfoRow(
              icon: Icons.business_outlined,
              label: 'Lugar de Trabajo',
              value: tutor.lugarTrabajo!,
            ),

          // Permisos y Autorizaciones
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (tutor.viveConEstudiante)
                _PermisoBadge(
                  icon: Icons.home_rounded,
                  label: 'Vive con el estudiante',
                  color: const Color(0xFF3B82F6),
                  isDark: isDark,
                ),
              if (tutor.autorizadoRecoger)
                _PermisoBadge(
                  icon: Icons.directions_walk_rounded,
                  label: 'Autorizado a recoger',
                  color: const Color(0xFF10B981),
                  isDark: isDark,
                ),
              if (tutor.recibeNotificaciones)
                _PermisoBadge(
                  icon: Icons.notifications_active_rounded,
                  label: 'Recibe notificaciones',
                  color: const Color(0xFF8B5CF6),
                  isDark: isDark,
                ),
              if (tutor.puedeAutorizarSalidas)
                _PermisoBadge(
                  icon: Icons.assignment_turned_in_rounded,
                  label: 'Autoriza salidas',
                  color: const Color(0xFFF59E0B),
                  isDark: isDark,
                ),
            ],
          ),

          if (tutor.observaciones != null &&
              tutor.observaciones!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Nota: ${tutor.observaciones}',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PermisoBadge extends StatelessWidget {
  const _PermisoBadge({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.isDark,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final bool isDark;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.035) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: accent),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: theme.dividerColor.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 18,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar, this._backgroundColor);

  final TabBar _tabBar;
  final Color _backgroundColor;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: _backgroundColor,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
