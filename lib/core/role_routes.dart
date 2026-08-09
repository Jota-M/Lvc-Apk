import 'package:flutter/material.dart';
import '../screens/dashboard/padre/padre_shell.dart';
import '../screens/dashboard/docente/docente_shell.dart';
import '../screens/dashboard/estudiante/estudiante_shell.dart';
import '../screens/dashboard/unsupported_role_screen.dart';

/// Mismo orden de prioridad que ROLE_ROUTES/PRIORITY en roleRoutes.ts del
/// frontend web: si el usuario tiene varios roles, gana el de más arriba.
const List<String> _prioridadRoles = [
  'super_admin',
  'admin',
  'secretaria',
  'docente',
  'padre',
  'estudiante',
];

/// Devuelve la pantalla shell correspondiente al rol de mayor prioridad
/// que tenga el usuario. Roles administrativos (todavía no soportados
/// en la app móvil) caen a una pantalla informativa.
Widget resolverPantallaPorRol(List<String> roles) {
  for (final rol in _prioridadRoles) {
    if (roles.contains(rol)) {
      switch (rol) {
        case 'docente':
          return const DocenteShell();
        case 'padre':
          return const PadreShell();
        case 'estudiante':
          return const EstudianteShell();
        default:
        // super_admin / admin / secretaria: sin dashboard móvil todavía.
          return const UnsupportedRoleScreen();
      }
    }
  }
  return const UnsupportedRoleScreen();
}