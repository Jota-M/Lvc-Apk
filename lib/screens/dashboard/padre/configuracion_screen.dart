import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/configuracion.dart';
import '../../../providers/configuracion_provider.dart';
import '../../../services/configuracion_service.dart';

const _meses = [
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

String _fechaCorta(DateTime f) => '${f.day} ${_meses[f.month - 1]} ${f.year}';

String _tiempoRelativo(DateTime f) {
  final diff = DateTime.now().difference(f);
  if (diff.isNegative)
    return _fechaCorta(f); // fechas futuras (vencimientos) van directo a fecha
  if (diff.inMinutes < 1) return 'Ahora mismo';
  if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
  if (diff.inDays < 7) return 'Hace ${diff.inDays}d';
  return _fechaCorta(f);
}

/// "Mi cuenta" — mismas 4 secciones que /dashboard/configuracion en la web
/// (Perfil, Contraseña, Sesiones, Actividad), sirven para cualquier rol
/// porque el backend no distingue: todo cuelga de req.user.id.
class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mi cuenta'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Perfil'),
              Tab(text: 'Contraseña'),
              Tab(text: 'Sesiones'),
              Tab(text: 'Actividad'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _PerfilTab(),
            _PasswordTab(),
            _SesionesTab(),
            _ActividadTab(),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TAB 1 — PERFIL
// ═══════════════════════════════════════════════════════════════

class _PerfilTab extends ConsumerWidget {
  const _PerfilTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfilAsync = ref.watch(perfilProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(perfilProvider),
      child: perfilAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          children: [
            const SizedBox(height: 80),
            Center(
              child: Text(
                'No se pudo cargar tu perfil: $e',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        data: (perfil) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _PerfilHeader(perfil: perfil),
            const SizedBox(height: 20),
            _EditarEmailCard(perfil: perfil),
          ],
        ),
      ),
    );
  }
}

class _PerfilHeader extends StatelessWidget {
  const _PerfilHeader({required this.perfil});
  final Perfil perfil;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Column(
      children: [
        CircleAvatar(
          radius: 38,
          backgroundColor: primary.withValues(alpha: 0.15),
          child: Text(
            perfil.username.isNotEmpty ? perfil.username[0].toUpperCase() : '?',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          perfil.username,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          perfil.email,
          style: TextStyle(
            fontSize: 13,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        if (perfil.verificado) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_rounded,
                  size: 13,
                  color: theme.colorScheme.onPrimary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Verificado',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _StatBox(
                label: 'Estado',
                valor: perfil.activo ? 'Activa' : 'Inactiva',
                color: perfil.activo
                    ? const Color(0xFF34C77B)
                    : theme.colorScheme.error,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatBox(
                label: 'Roles',
                valor: '${perfil.roles.length}',
                color: primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (perfil.ultimoAcceso != null)
          _InfoRow(
            icon: Icons.access_time_rounded,
            label: 'Último acceso',
            valor: _tiempoRelativo(perfil.ultimoAcceso!),
          ),
        const SizedBox(height: 8),
        _InfoRow(
          icon: Icons.calendar_today_rounded,
          label: 'Miembro desde',
          valor: _fechaCorta(perfil.createdAt),
        ),
        if (perfil.roles.isNotEmpty) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Roles asignados',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: perfil.roles
                .map(
                  (r) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      r.nombre,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.valor,
    required this.color,
  });
  final String label;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            valor,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.valor,
  });
  final IconData icon;
  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: primary),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
          const Spacer(),
          Text(
            valor,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditarEmailCard extends ConsumerStatefulWidget {
  const _EditarEmailCard({required this.perfil});
  final Perfil perfil;

  @override
  ConsumerState<_EditarEmailCard> createState() => _EditarEmailCardState();
}

class _EditarEmailCardState extends ConsumerState<_EditarEmailCard> {
  late final TextEditingController _controller;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.perfil.email);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _cambio =>
      _controller.text.trim() != widget.perfil.email &&
      _controller.text.trim().isNotEmpty;

  Future<void> _guardar() async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ConfiguracionService.actualizarEmail(_controller.text.trim());
      ref.invalidate(perfilProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Email actualizado')));
      }
    } on DioException catch (e) {
      setState(
        () => _error =
            e.response?.data?['message'] ?? 'No se pudo actualizar el email',
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Correo electrónico',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              isDense: true,
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _cambio && !_guardando ? _guardar : null,
              child: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Guardar cambios'),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TAB 2 — CONTRASEÑA
// ═══════════════════════════════════════════════════════════════

class _PasswordTab extends StatefulWidget {
  const _PasswordTab();

  @override
  State<_PasswordTab> createState() => _PasswordTabState();
}

class _PasswordTabState extends State<_PasswordTab> {
  final _actualCtrl = TextEditingController();
  final _nuevaCtrl = TextEditingController();
  final _confirmacionCtrl = TextEditingController();
  bool _verActual = false;
  bool _verNueva = false;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _actualCtrl.dispose();
    _nuevaCtrl.dispose();
    _confirmacionCtrl.dispose();
    super.dispose();
  }

  bool get _minimoOk => _nuevaCtrl.text.length >= 8;
  bool get _coincidenOk =>
      _confirmacionCtrl.text.isNotEmpty &&
      _nuevaCtrl.text == _confirmacionCtrl.text;
  bool get _puedeGuardar =>
      _actualCtrl.text.isNotEmpty &&
      _nuevaCtrl.text.isNotEmpty &&
      _confirmacionCtrl.text.isNotEmpty &&
      !_guardando;

  Future<void> _guardar() async {
    setState(() {
      _error = null;
    });
    if (_nuevaCtrl.text != _confirmacionCtrl.text) {
      setState(() => _error = 'Las contraseñas nuevas no coinciden');
      return;
    }
    if (_nuevaCtrl.text.length < 8) {
      setState(() => _error = 'La contraseña debe tener al menos 8 caracteres');
      return;
    }
    setState(() => _guardando = true);
    try {
      await ConfiguracionService.cambiarPassword(
        actual: _actualCtrl.text,
        nueva: _nuevaCtrl.text,
        confirmacion: _confirmacionCtrl.text,
      );
      _actualCtrl.clear();
      _nuevaCtrl.clear();
      _confirmacionCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Contraseña actualizada')));
      }
    } on DioException catch (e) {
      setState(
        () => _error =
            e.response?.data?['message'] ?? 'No se pudo cambiar la contraseña',
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (_error != null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: theme.colorScheme.error.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        TextField(
          controller: _actualCtrl,
          obscureText: !_verActual,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Contraseña actual',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(
                _verActual
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 18,
              ),
              onPressed: () => setState(() => _verActual = !_verActual),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nuevaCtrl,
          obscureText: !_verNueva,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Contraseña nueva',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(
                _verNueva
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 18,
              ),
              onPressed: () => setState(() => _verNueva = !_verNueva),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _confirmacionCtrl,
          obscureText: !_verNueva,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Confirmar contraseña nueva',
            border: const OutlineInputBorder(),
            errorText: _confirmacionCtrl.text.isNotEmpty && !_coincidenOk
                ? 'No coincide'
                : null,
          ),
        ),
        const SizedBox(height: 16),
        _RequisitoRow(cumple: _minimoOk, texto: 'Al menos 8 caracteres'),
        const SizedBox(height: 6),
        _RequisitoRow(cumple: _coincidenOk, texto: 'Las contraseñas coinciden'),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _puedeGuardar ? _guardar : null,
            child: _guardando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Actualizar contraseña'),
          ),
        ),
      ],
    );
  }
}

class _RequisitoRow extends StatelessWidget {
  const _RequisitoRow({required this.cumple, required this.texto});
  final bool cumple;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = cumple
        ? const Color(0xFF34C77B)
        : theme.colorScheme.onSurface.withValues(alpha: 0.4);
    return Row(
      children: [
        Icon(
          cumple
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 7),
        Text(texto, style: TextStyle(fontSize: 12.5, color: color)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TAB 3 — SESIONES
// ═══════════════════════════════════════════════════════════════

class _SesionesTab extends ConsumerWidget {
  const _SesionesTab();

  Future<void> _confirmarCerrarTodas(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar todas las demás sesiones?'),
        content: const Text(
          'Vas a cerrar la sesión en todos tus otros dispositivos. Tendrás que volver a iniciar sesión ahí.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cerrar sesiones'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    try {
      final cerradas = await ConfiguracionService.cerrarTodasLasSesiones();
      ref.invalidate(sesionesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$cerradas sesión(es) cerrada(s)')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo cerrar las sesiones')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesionesAsync = ref.watch(sesionesProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(sesionesProvider),
      child: sesionesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          children: [
            const SizedBox(height: 80),
            Center(
              child: Text(
                'No se pudieron cargar las sesiones: $e',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        data: (sesiones) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (sesiones.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: OutlinedButton.icon(
                  onPressed: () => _confirmarCerrarTodas(context, ref),
                  icon: const Icon(Icons.logout_rounded, size: 16),
                  label: const Text('Cerrar todas las demás sesiones'),
                ),
              ),
            ...sesiones.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SesionCard(
                  sesion: entry.value,
                  esActual: entry.key == 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SesionCard extends ConsumerStatefulWidget {
  const _SesionCard({required this.sesion, required this.esActual});
  final Sesion sesion;
  final bool esActual;

  @override
  ConsumerState<_SesionCard> createState() => _SesionCardState();
}

class _SesionCardState extends ConsumerState<_SesionCard> {
  bool _cerrando = false;

  Future<void> _cerrar() async {
    setState(() => _cerrando = true);
    try {
      await ConfiguracionService.cerrarSesion(widget.sesion.id);
      ref.invalidate(sesionesProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo cerrar esa sesión')),
        );
      }
    } finally {
      if (mounted) setState(() => _cerrando = false);
    }
  }

  IconData get _icono {
    switch (widget.sesion.tipoDispositivo) {
      case TipoDispositivo.movil:
        return Icons.smartphone_rounded;
      case TipoDispositivo.tablet:
        return Icons.tablet_mac_rounded;
      case TipoDispositivo.escritorio:
        return Icons.computer_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final s = widget.sesion;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: widget.esActual
            ? primary.withValues(alpha: 0.06)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: widget.esActual
              ? primary.withValues(alpha: 0.3)
              : theme.dividerColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(_icono, color: theme.colorScheme.onPrimary, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${s.nombreDispositivo} · ${s.nombreNavegador}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    if (widget.esActual)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Sesión actual',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (s.ipAddress.isNotEmpty)
                  _FilaDato(
                    icon: Icons.public_rounded,
                    texto: [
                      s.ipAddress,
                      s.ubicacion,
                    ].where((e) => e != null && e.isNotEmpty).join(' · '),
                  ),
                _FilaDato(
                  icon: Icons.calendar_today_rounded,
                  texto: 'Iniciada ${_tiempoRelativo(s.createdAt)}',
                ),
                _FilaDato(
                  icon: Icons.timer_outlined,
                  texto: 'Expira ${_tiempoRelativo(s.expiresAt)}',
                ),
              ],
            ),
          ),
          if (!widget.esActual)
            _cerrando
                ? const Padding(
                    padding: EdgeInsets.all(6),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                    onPressed: _cerrar,
                    tooltip: 'Cerrar sesión',
                  ),
        ],
      ),
    );
  }
}

class _FilaDato extends StatelessWidget {
  const _FilaDato({required this.icon, required this.texto});
  final IconData icon;
  final String texto;

  @override
  Widget build(BuildContext context) {
    if (texto.trim().isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(
            icon,
            size: 12.5,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TAB 4 — ACTIVIDAD
// ═══════════════════════════════════════════════════════════════

class _ActividadTab extends ConsumerWidget {
  const _ActividadTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(actividadProvider);
    final notifier = ref.read(actividadProvider.notifier);

    return RefreshIndicator(
      onRefresh: notifier.refrescar,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
            notifier.cargarMas();
          }
          return false;
        },
        child: estado.isLoading && estado.actividades.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : estado.actividades.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 100),
                  Center(child: Text('📋', style: TextStyle(fontSize: 36))),
                  SizedBox(height: 8),
                  Center(child: Text('Sin actividad registrada todavía')),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: estado.actividades.length + (estado.hayMas ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  if (i >= estado.actividades.length) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  return _ActividadTile(actividad: estado.actividades[i]);
                },
              ),
      ),
    );
  }
}

class _ActividadTile extends StatelessWidget {
  const _ActividadTile({required this.actividad});
  final Actividad actividad;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = actividad;

    final Color color;
    final IconData icono;
    switch (a.resultado) {
      case ResultadoActividad.exitoso:
        color = const Color(0xFF34C77B);
        icono = Icons.check_circle_rounded;
        break;
      case ResultadoActividad.fallido:
        color = theme.colorScheme.error;
        icono = Icons.cancel_rounded;
        break;
      case ResultadoActividad.pendiente:
        color = const Color(0xFFF59E0B);
        icono = Icons.hourglass_top_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 16, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        a.accion.replaceAll('_', ' '),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    Text(
                      _tiempoRelativo(a.createdAt),
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.45,
                        ),
                      ),
                    ),
                  ],
                ),
                if (a.mensaje != null && a.mensaje!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    a.mensaje!,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
                if (a.modulo != null || a.ipAddress != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    [
                      a.modulo,
                      a.ipAddress,
                    ].where((e) => e != null && e.isNotEmpty).join(' · '),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
