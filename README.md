# Plan: notificaciones push (FCM) para LVC

## Objetivo
Cuando el admin envía una notificación con el canal **interno**, debe aparecer en la barra del celular de cada destinatario.

Repos: backend `Api-HighSchool` (Node, Express 5, ESM, PostgreSQL) y app `Lvc-Apk` (Flutter, Riverpod, Dio).

## Ya está hecho (no rehacer)
- Proyecto Firebase `lvc-plataform`, paquete `bo.lvc.plataform` (se escribe así, no corregirlo).
- `android/app/google-services.json`, `android/settings.gradle.kts` y `android/app/build.gradle.kts` configurados.
- Dependencias `firebase_core` y `firebase_messaging` agregadas en `pubspec.yaml`.

## Reglas
- No subir a Git la clave de cuenta de servicio ni el `.env`.
- Si falta la credencial de Firebase (o es inválida), el backend arranca igual, sin push.
- Un fallo del push no debe afectar a WhatsApp, correo ni bandeja interna.
- En pruebas, desmarcar WhatsApp y correo.

## Backend
- [x] 1. `npm install firebase-admin`.
- [x] 2. Migración `src/db/dispositivo_push.sql`: tabla `dispositivo_push` con `token TEXT PRIMARY KEY`, `usuario_id INTEGER NOT NULL` (FK a `usuarios`, `ON DELETE CASCADE`) y `updated_at`; índice por `usuario_id`.
- [x] 3. `src/utils/pushService.js`:
   - Credencial desde `FIREBASE_SERVICE_ACCOUNT_B64` (JSON en base64), inicialización protegida con `try/catch` y chequeo de `admin.apps.length`.
   - `enviarPush(usuarioIds, notif)` con `sendEachForMulticast`, en lotes de 500, prioridad alta, `body` truncado a 240 caracteres y `data.notificacion_id` como string.
   - Borrar tokens con error `messaging/registration-token-not-registered` o `messaging/invalid-registration-token`.
- [x] 4. `src/routes/dispositivoPushRoutes.js`, con `authenticate` (de `../Middlewares/auth.js`):
   - `POST /` guarda el token para `req.user.id` (upsert), validando string no vacío.
   - `DELETE /` borra el token solo si es del usuario, leyendo de forma segura para Express 5 (`req.body?.token ?? req.query?.token`).
- [x] 5. `src/app.js`: montar en `app.use('/dispositivos', dispositivoPushRoutes)`.
- [x] 6. `src/utils/notificacionDispatcher.js`: si `notif.enviar_interno`, llamar a `enviarPush` en paralelo con los otros canales, capturando errores.
- [x] 7. `src/models/Notificacion.js`, `resolverDestinatarios`: quitado el filtro `celular IS NOT NULL` de docentes y padres; en `insertarDestinatarios`, se recorta `celular`/`email` con `.trim()` para que quienes no tengan celular queden como `omitido` solo en WhatsApp.

## App
- [x] 1. `lib/main.dart`: `WidgetsFlutterBinding.ensureInitialized()` y `await Firebase.initializeApp()` protegido por plataforma (Android/iOS) y `try/catch` antes de `runApp`.
- [x] 2. `lib/services/push_service.dart`:
   - `registrar()`: pedir permiso, obtener token y `POST /dispositivos`; escuchar `onTokenRefresh` una sola vez (validando que haya sesión activa).
   - `quitar()`: cancelar suscripción de `onTokenRefresh`, `DELETE /dispositivos` con timeout corto (4s) y `deleteToken()`, sin bloquear el logout si falla.
   - Guardado seguro `Firebase.apps.isNotEmpty` para no romper tests ni plataformas sin Firebase.
- [x] 3. `lib/providers/auth_provider.dart`: llamar a `registrar()` de forma no bloqueante (`unawaited`) tras asignar el estado autenticado en login y restauración de sesión; llamar a `quitar()` **antes** de `AuthService.logout()`.
- [x] 4. `lib/app.dart` (primer plano y tap):
   - Con la app abierta (`onMessage`): refrescar badge y bandeja.
   - Al tocar el aviso (`onMessageOpenedApp` y `getInitialMessage`): abrir `AvisoDetalleScreen` usando `notificacion_id`.

## Despliegue
1. Generar la clave en Firebase: Configuración del proyecto → Cuentas de servicio.
2. Convertirla a base64 y ponerla en el `.env` del VPS (`FIREBASE_SERVICE_ACCOUNT_B64`).
3. Ejecutar la migración `src/db/dispositivo_push.sql` y redesplegar.

## Criterios de aceptación
- [ ] Al iniciar sesión aparece una fila en `dispositivo_push`.
- [ ] Con la app minimizada, un envío individual solo interno llega a la barra.
- [ ] Con la app cerrada desde recientes, también llega.
- [ ] Tras cerrar sesión, ese celular ya no recibe avisos de la cuenta.
- [ ] Sin `FIREBASE_SERVICE_ACCOUNT_B64`, el backend funciona normal.
