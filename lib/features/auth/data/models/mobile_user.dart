// ============================================================================
// CETAM - Centro Tecnológico de Análisis y Modelado
// ============================================================================
// Proyecto:        Order QR Mobile App
// Archivo:         mobile_user.dart
// Descripción:     Modelo de datos de usuario móvil con información de dispositivo
// Autor:           CETAM Development Team
// Fecha creación:  2024-01-12
// Última modificación: 2024-01-18
// Versión:         1.3.0
// ============================================================================
// Changelog:
// - 2024-01-12: Creación inicial del modelo MobileUser con campos básicos
// - 2024-01-15: Añadidos campos de versión de app y OS para telemetría
// - 2024-01-18: Agregado campo lastActiveAt para tracking de actividad
// ============================================================================

/// Modelo de datos que representa un usuario móvil con información del dispositivo.
///
/// Este modelo almacena información específica de la aplicación móvil, incluyendo
/// detalles del dispositivo, token para notificaciones push, y datos de telemetría.
/// Es complementario al modelo [AuthUser] y se crea automáticamente cuando un
/// usuario accede desde la aplicación móvil.
///
/// **Diferencia entre AuthUser y MobileUser:**
/// ```
/// AuthUser:
/// - Información general del usuario (email, nombre, etc.)
/// - Compartida entre web y móvil
/// - Enfoque: Identidad del usuario
///
/// MobileUser:
/// - Información específica del dispositivo móvil
/// - Solo para app móvil
/// - Enfoque: Telemetría y notificaciones push
/// ```
///
/// **Flujo de creación:**
/// ```
/// 1. Usuario hace login desde app móvil
///    ↓
/// 2. App obtiene información del dispositivo:
///    - Device ID (UUID único)
///    - Tipo de dispositivo (android/ios)
///    - Modelo del dispositivo
///    - Versión del OS
///    - Versión de la app
///    ↓
/// 3. App solicita permiso para notificaciones
///    ↓
/// 4. App obtiene FCM token de Firebase
///    ↓
/// 5. App envía todo al backend en login/registro
///    ↓
/// 6. Backend crea/actualiza registro MobileUser
///    ↓
/// 7. Backend puede enviar notificaciones push a este dispositivo
/// ```
///
/// **Propósito principal: Notificaciones Push**
/// El campo más importante es [fcmToken], que permite al backend enviar
/// notificaciones push específicas a este dispositivo mediante Firebase
/// Cloud Messaging (FCM).
///
/// **Actualización del registro:**
/// ```dart
/// // Al iniciar la app, actualizar información
/// Future<void> updateMobileUserInfo() async {
///   final deviceInfo = await getDeviceInfo();
///   final fcmToken = await FirebaseMessaging.instance.getToken();
///
///   await apiService.post('/mobile-users/update', data: {
///     'device_id': deviceInfo.id,
///     'fcm_token': fcmToken,
///     'device_type': Platform.isAndroid ? 'android' : 'ios',
///     'device_model': deviceInfo.model,
///     'os_version': deviceInfo.osVersion,
///     'app_version': packageInfo.version,
///   });
/// }
/// ```
///
/// **Uso para notificaciones:**
/// ```dart
/// // Backend (Laravel)
/// public function sendOrderNotification($orderId) {
///     $order = Order::find($orderId);
///     $user = $order->user;
///     $mobileUser = $user->mobileUser;
///
///     if ($mobileUser && $mobileUser->fcm_token) {
///         // Enviar notificación push
///         FCM::send($mobileUser->fcm_token, [
///             'title' => 'Actualización de orden',
///             'body' => 'Tu orden #' . $orderId . ' ha sido actualizada',
///             'data' => ['order_id' => $orderId]
///         ]);
///     }
/// }
/// ```
///
/// **Relación con base de datos:**
/// ```sql
/// mobile_users:
///   - id (PK)
///   - user_id (FK → users.id)  // Vinculado con AuthUser
///   - device_id (UNIQUE)
///   - fcm_token
///   - device_type
///   - device_model
///   - os_version
///   - app_version
///   - last_active_at
///   - created_at
///   - updated_at
/// ```
///
/// **Telemetría y estadísticas:**
/// Los campos de versión permiten al backend:
/// - Detectar usuarios con versiones antiguas de la app
/// - Enviar notificaciones específicas por versión
/// - Generar estadísticas de adopción de versiones
/// - Identificar problemas específicos de versiones/dispositivos
///
/// **Ejemplo de consulta de estadísticas:**
/// ```dart
/// // Obtener distribución de versiones de app
/// Future<Map<String, int>> getAppVersionStats() async {
///   final response = await dio.get('/admin/mobile-users/stats/versions');
///   return Map<String, int>.from(response.data);
///   // Retorna: {"1.0.0": 45, "1.1.0": 120, "1.2.0": 35}
/// }
/// ```
///
/// **Tracking de actividad:**
/// El campo [lastActiveAt] se actualiza automáticamente en cada petición al
/// backend, permitiendo identificar usuarios inactivos y enviar notificaciones
/// de re-engagement.
///
/// **Formato JSON esperado del servidor:**
/// ```json
/// {
///   "mobile_user_id": 789,
///   "device_id": "550e8400-e29b-41d4-a716-446655440000",
///   "fcm_token": "fGcm...token...xyz",
///   "device_type": "android",
///   "device_model": "Samsung Galaxy S21",
///   "os_version": "Android 13",
///   "app_version": "1.2.0",
///   "created_at": "2024-01-12T08:00:00Z",
///   "updated_at": "2024-01-18T15:30:00Z",
///   "last_active_at": "2024-01-18T15:30:00Z"
/// }
/// ```
///
/// **Ver también:**
/// - [AuthUser] - Modelo de usuario autenticado (información general)
/// - [NotificationService] - Servicio que gestiona FCM tokens
/// - [DeviceInfoPlugin] - Plugin para obtener información del dispositivo
/// - [PackageInfo] - Plugin para obtener versión de la app
class MobileUser {
  /// ID único del registro de usuario móvil.
  ///
  /// Identificador primario del registro en la tabla `mobile_users`.
  /// Diferente de [AuthUser.userId].
  ///
  /// **Relación:**
  /// ```sql
  /// mobile_users.id = mobileUserId
  /// mobile_users.user_id → users.id (AuthUser.userId)
  /// ```
  ///
  /// **Uso:**
  /// ```dart
  /// // Actualizar información del dispositivo
  /// await dio.put(
  ///   '/mobile-users/${mobileUser.mobileUserId}',
  ///   data: {...},
  /// );
  /// ```
  final int mobileUserId;

  /// UUID único del dispositivo.
  ///
  /// **Requerido:** Este campo SIEMPRE debe estar presente.
  ///
  /// Identificador único del dispositivo físico. Es el mismo valor usado en
  /// [AuthUser.currentDeviceId] para validación de dispositivo único.
  ///
  /// **Formato:**
  /// UUID v4 o identificador único del dispositivo
  /// Ejemplo: `"550e8400-e29b-41d4-a716-446655440000"`
  ///
  /// **Obtención:**
  /// ```dart
  /// import 'package:device_info_plus/device_info_plus.dart';
  ///
  /// Future<String> getDeviceId() async {
  ///   final deviceInfo = DeviceInfoPlugin();
  ///
  ///   if (Platform.isAndroid) {
  ///     final androidInfo = await deviceInfo.androidInfo;
  ///     return androidInfo.id;  // Android ID
  ///   } else if (Platform.isIOS) {
  ///     final iosInfo = await deviceInfo.iosInfo;
  ///     return iosInfo.identifierForVendor ?? '';  // iOS Vendor ID
  ///   }
  ///
  ///   return '';
  /// }
  /// ```
  ///
  /// **Seguridad:**
  /// - Campo ÚNICO en la base de datos (constraint)
  /// - Un dispositivo = un registro de MobileUser
  /// - Permite identificar intentos de login desde múltiples dispositivos
  final String deviceId;

  /// Token de Firebase Cloud Messaging para notificaciones push.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// Token único generado por Firebase que identifica este dispositivo en
  /// el servicio de notificaciones push. El backend usa este token para
  /// enviar notificaciones específicas a este dispositivo.
  ///
  /// **Formato:**
  /// String largo de Firebase, ejemplo:
  /// ```
  /// "fGcm5jK...muy-largo...xyz123"
  /// ```
  ///
  /// **Presente cuando:**
  /// - Usuario otorgó permiso para notificaciones
  /// - Firebase pudo generar el token
  /// - App envió el token al backend
  ///
  /// **Ausente (null) cuando:**
  /// - Usuario denegó permiso de notificaciones
  /// - Firebase no está configurado correctamente
  /// - Primera apertura antes de solicitar permiso
  ///
  /// **Obtención y envío:**
  /// ```dart
  /// import 'package:firebase_messaging/firebase_messaging.dart';
  ///
  /// Future<void> setupNotifications() async {
  ///   // Solicitar permiso
  ///   final messaging = FirebaseMessaging.instance;
  ///   final settings = await messaging.requestPermission(
  ///     alert: true,
  ///     badge: true,
  ///     sound: true,
  ///   );
  ///
  ///   if (settings.authorizationStatus == AuthorizationStatus.authorized) {
  ///     // Obtener token
  ///     final token = await messaging.getToken();
  ///
  ///     if (token != null) {
  ///       // Enviar al backend
  ///       await apiService.post('/mobile-users/update-token', data: {
  ///         'fcm_token': token,
  ///       });
  ///     }
  ///   }
  /// }
  /// ```
  ///
  /// **Renovación del token:**
  /// Los tokens FCM pueden cambiar. La app debe escuchar cambios:
  /// ```dart
  /// FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
  ///   // Actualizar en backend
  ///   await apiService.post('/mobile-users/update-token', data: {
  ///     'fcm_token': newToken,
  ///   });
  /// });
  /// ```
  ///
  /// **Uso en backend para enviar notificaciones:**
  /// ```php
  /// // Laravel + FCM
  /// if ($mobileUser->fcm_token) {
  ///     FCM::sendTo($mobileUser->fcm_token, [
  ///         'notification' => [
  ///             'title' => '¡Nueva orden!',
  ///             'body' => 'Tienes una nueva orden #12345',
  ///         ],
  ///         'data' => [
  ///             'order_id' => 12345,
  ///             'type' => 'new_order',
  ///         ],
  ///     ]);
  /// }
  /// ```
  final String? fcmToken;

  /// Tipo de dispositivo (plataforma del sistema operativo).
  ///
  /// **Requerido:** Este campo SIEMPRE debe estar presente.
  ///
  /// Indica la plataforma del dispositivo donde corre la app.
  ///
  /// **Valores válidos:**
  /// - `"android"` - Dispositivo Android
  /// - `"ios"` - Dispositivo iOS (iPhone/iPad)
  ///
  /// **Obtención:**
  /// ```dart
  /// import 'dart:io';
  ///
  /// String getDeviceType() {
  ///   if (Platform.isAndroid) {
  ///     return 'android';
  ///   } else if (Platform.isIOS) {
  ///     return 'ios';
  ///   }
  ///   return 'unknown';
  /// }
  /// ```
  ///
  /// **Uso para estadísticas:**
  /// ```dart
  /// // Obtener distribución Android vs iOS
  /// Future<Map<String, int>> getPlatformStats() async {
  ///   final response = await dio.get('/admin/stats/platforms');
  ///   return {
  ///     'android': response.data['android'],
  ///     'ios': response.data['ios'],
  ///   };
  /// }
  /// ```
  ///
  /// **Uso para notificaciones específicas:**
  /// ```dart
  /// // Backend puede enviar notificaciones específicas por plataforma
  /// if (mobileUser.deviceType == 'ios') {
  ///   // Configuración específica de iOS (sound, badge)
  ///   sendIOSNotification(...);
  /// } else {
  ///   // Configuración específica de Android (channel, priority)
  ///   sendAndroidNotification(...);
  /// }
  /// ```
  final String deviceType;

  /// Modelo específico del dispositivo.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// Nombre del modelo/marca del dispositivo físico.
  ///
  /// **Ejemplos:**
  /// - Android: `"Samsung Galaxy S21"`, `"Xiaomi Redmi Note 10"`
  /// - iOS: `"iPhone 13 Pro"`, `"iPad Air (5th generation)"`
  ///
  /// **Obtención:**
  /// ```dart
  /// import 'package:device_info_plus/device_info_plus.dart';
  ///
  /// Future<String?> getDeviceModel() async {
  ///   final deviceInfo = DeviceInfoPlugin();
  ///
  ///   if (Platform.isAndroid) {
  ///     final androidInfo = await deviceInfo.androidInfo;
  ///     return '${androidInfo.manufacturer} ${androidInfo.model}';
  ///     // Ejemplo: "Samsung SM-G991B"
  ///   } else if (Platform.isIOS) {
  ///     final iosInfo = await deviceInfo.iosInfo;
  ///     return iosInfo.utsname.machine;
  ///     // Ejemplo: "iPhone14,2" (código interno)
  ///   }
  ///
  ///   return null;
  /// }
  /// ```
  ///
  /// **Uso para soporte técnico:**
  /// Permite identificar problemas específicos de modelos de dispositivos.
  /// Ejemplo: Si hay crashes solo en "Xiaomi Redmi Note 8", podemos
  /// identificar el patrón.
  final String? deviceModel;

  /// Versión del sistema operativo.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// Versión del OS del dispositivo.
  ///
  /// **Ejemplos:**
  /// - Android: `"Android 13"`, `"Android 11"`
  /// - iOS: `"iOS 17.2"`, `"iOS 16.5"`
  ///
  /// **Obtención:**
  /// ```dart
  /// import 'package:device_info_plus/device_info_plus.dart';
  ///
  /// Future<String?> getOsVersion() async {
  ///   final deviceInfo = DeviceInfoPlugin();
  ///
  ///   if (Platform.isAndroid) {
  ///     final androidInfo = await deviceInfo.androidInfo;
  ///     return 'Android ${androidInfo.version.release}';
  ///     // Ejemplo: "Android 13"
  ///   } else if (Platform.isIOS) {
  ///     final iosInfo = await deviceInfo.iosInfo;
  ///     return 'iOS ${iosInfo.systemVersion}';
  ///     // Ejemplo: "iOS 17.2"
  ///   }
  ///
  ///   return null;
  /// }
  /// ```
  ///
  /// **Uso para compatibilidad:**
  /// Permite detectar usuarios con versiones antiguas del OS:
  /// ```dart
  /// // Backend puede advertir si la versión del OS es muy antigua
  /// if (mobileUser.osVersion == 'Android 8' ||
  ///     mobileUser.osVersion == 'iOS 12') {
  ///   sendUpdateOSNotification();
  /// }
  /// ```
  final String? osVersion;

  /// Versión de la aplicación instalada.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// Versión actual de la app que el usuario tiene instalada.
  ///
  /// **Formato:**
  /// Semantic versioning: `"MAJOR.MINOR.PATCH"`
  /// Ejemplos: `"1.0.0"`, `"1.2.5"`, `"2.0.0-beta.1"`
  ///
  /// **Obtención:**
  /// ```dart
  /// import 'package:package_info_plus/package_info_plus.dart';
  ///
  /// Future<String?> getAppVersion() async {
  ///   final packageInfo = await PackageInfo.fromPlatform();
  ///   return packageInfo.version;
  ///   // Ejemplo: "1.2.0"
  /// }
  /// ```
  ///
  /// **Uso crítico - Actualizaciones forzadas:**
  /// ```dart
  /// // Al iniciar app, verificar versión mínima requerida
  /// Future<void> checkAppVersion() async {
  ///   final response = await dio.get('/config/min-version');
  ///   final minVersion = response.data['min_version'];  // "1.1.0"
  ///   final currentVersion = await getAppVersion();     // "1.0.5"
  ///
  ///   if (_compareVersions(currentVersion, minVersion) < 0) {
  ///     // Versión obsoleta - forzar actualización
  ///     showUpdateRequiredDialog(canDismiss: false);
  ///   }
  /// }
  /// ```
  ///
  /// **Uso para estadísticas de adopción:**
  /// ```dart
  /// // Backend puede ver cuántos usuarios tienen cada versión
  /// // Útil para decidir cuándo deprecar soporte de versiones antiguas
  /// ```
  final String? appVersion;

  /// Fecha y hora de creación del registro.
  ///
  /// **Requerido:** Este campo SIEMPRE debe estar presente.
  ///
  /// Timestamp de cuando se creó este registro de usuario móvil en la base
  /// de datos. Típicamente coincide con la primera vez que el usuario usó
  /// la app desde este dispositivo.
  ///
  /// **Formato en JSON:**
  /// ISO 8601 UTC: `"2024-01-12T08:00:00.000000Z"`
  ///
  /// **Uso:**
  /// ```dart
  /// // Calcular antigüedad del usuario en la app
  /// final daysSinceInstall = DateTime.now().difference(mobileUser.createdAt).inDays;
  /// print('Usuario usando la app hace $daysSinceInstall días');
  /// ```
  final DateTime createdAt;

  /// Fecha y hora de la última actualización del registro.
  ///
  /// **Requerido:** Este campo SIEMPRE debe estar presente.
  ///
  /// Timestamp de cuando se actualizó por última vez este registro. Se
  /// actualiza automáticamente cada vez que cambia algún campo (fcmToken,
  /// appVersion, etc.).
  ///
  /// **Formato en JSON:**
  /// ISO 8601 UTC: `"2024-01-18T15:30:00.000000Z"`
  ///
  /// **Se actualiza cuando:**
  /// - FCM token se renueva
  /// - Usuario actualiza la app (appVersion cambia)
  /// - Usuario actualiza el OS (osVersion cambia)
  /// - Cualquier campo del registro se modifica
  final DateTime updatedAt;

  /// Fecha y hora de la última actividad del usuario.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// Timestamp de la última vez que el usuario abrió la app o realizó alguna
  /// acción. Se actualiza automáticamente en cada petición al backend mediante
  /// un middleware.
  ///
  /// **Formato en JSON:**
  /// ISO 8601 UTC: `"2024-01-18T15:30:00.000000Z"`
  ///
  /// **Actualización automática:**
  /// ```php
  /// // Laravel Middleware
  /// public function handle($request, Closure $next) {
  ///     $response = $next($request);
  ///
  ///     if ($user = $request->user()) {
  ///         $user->mobileUser()->update([
  ///             'last_active_at' => now()
  ///         ]);
  ///     }
  ///
  ///     return $response;
  /// }
  /// ```
  ///
  /// **Uso para identificar usuarios inactivos:**
  /// ```dart
  /// // Obtener usuarios inactivos (> 30 días sin actividad)
  /// Future<List<MobileUser>> getInactiveUsers() async {
  ///   final response = await dio.get('/admin/users/inactive');
  ///   return (response.data as List)
  ///       .map((json) => MobileUser.fromJson(json))
  ///       .toList();
  /// }
  ///
  /// // Enviar notificación de re-engagement
  /// for (final user in inactiveUsers) {
  ///   if (user.lastActiveAt != null) {
  ///     final daysSinceActive =
  ///         DateTime.now().difference(user.lastActiveAt!).inDays;
  ///
  ///     if (daysSinceActive >= 30) {
  ///       sendReEngagementNotification(user.fcmToken);
  ///     }
  ///   }
  /// }
  /// ```
  ///
  /// **Mostrar en UI:**
  /// ```dart
  /// if (mobileUser.lastActiveAt != null) {
  ///   final lastActive = DateFormat('dd/MM/yyyy HH:mm')
  ///       .format(mobileUser.lastActiveAt!);
  ///   Text('Última actividad: $lastActive');
  /// }
  /// ```
  final DateTime? lastActiveAt;

  /// Constructor del modelo [MobileUser].
  ///
  /// Crea una instancia inmutable del usuario móvil con información del
  /// dispositivo y telemetría.
  ///
  /// **Parámetros requeridos:**
  /// - [mobileUserId]: ID único del registro de usuario móvil
  /// - [deviceId]: UUID único del dispositivo
  /// - [deviceType]: Tipo de dispositivo ("android" o "ios")
  /// - [createdAt]: Fecha de creación del registro
  /// - [updatedAt]: Fecha de última actualización
  ///
  /// **Parámetros opcionales:**
  /// - [fcmToken]: Token de Firebase para notificaciones push
  /// - [deviceModel]: Modelo específico del dispositivo
  /// - [osVersion]: Versión del sistema operativo
  /// - [appVersion]: Versión de la aplicación instalada
  /// - [lastActiveAt]: Fecha de última actividad del usuario
  ///
  /// **Ejemplo de uso directo (poco común):**
  /// ```dart
  /// final mobileUser = MobileUser(
  ///   mobileUserId: 789,
  ///   deviceId: '550e8400-e29b-41d4-a716-446655440000',
  ///   fcmToken: 'fGcm5jK...xyz123',
  ///   deviceType: 'android',
  ///   deviceModel: 'Samsung Galaxy S21',
  ///   osVersion: 'Android 13',
  ///   appVersion: '1.2.0',
  ///   createdAt: DateTime(2024, 1, 12, 8, 0),
  ///   updatedAt: DateTime(2024, 1, 18, 15, 30),
  /// );
  /// ```
  ///
  /// **Nota:** En la práctica, casi siempre se usa el factory [fromJson] en lugar
  /// del constructor directo, ya que los datos vienen del servidor en JSON.
  MobileUser({
    required this.mobileUserId,
    required this.deviceId,
    this.fcmToken,
    required this.deviceType,
    this.deviceModel,
    this.osVersion,
    this.appVersion,
    required this.createdAt,
    required this.updatedAt,
    this.lastActiveAt,
  });

  /// Factory constructor para crear un [MobileUser] desde JSON.
  ///
  /// Parsea la respuesta JSON del servidor y crea una instancia del modelo
  /// con todos los campos mapeados correctamente. Utiliza casting explícito
  /// con `as` para mayor seguridad de tipos.
  ///
  /// **Mapeo de campos JSON → Dart:**
  /// ```
  /// JSON (snake_case)          →  Dart (camelCase)
  /// ────────────────────────────────────────────────────
  /// mobile_user_id             →  mobileUserId
  /// device_id                  →  deviceId
  /// fcm_token                  →  fcmToken
  /// device_type                →  deviceType
  /// device_model               →  deviceModel
  /// os_version                 →  osVersion
  /// app_version                →  appVersion
  /// created_at (ISO 8601)      →  createdAt (DateTime)
  /// updated_at (ISO 8601)      →  updatedAt (DateTime)
  /// last_active_at (ISO 8601)  →  lastActiveAt (DateTime?)
  /// ```
  ///
  /// **Parseo de fechas:**
  /// ```dart
  /// // Campos requeridos
  /// createdAt: DateTime.parse(json['created_at'] as String)
  /// updatedAt: DateTime.parse(json['updated_at'] as String)
  ///
  /// // Campo opcional
  /// lastActiveAt: json['last_active_at'] != null
  ///     ? DateTime.parse(json['last_active_at'] as String)
  ///     : null
  /// ```
  ///
  /// **Ejemplo JSON de entrada:**
  /// ```json
  /// {
  ///   "mobile_user_id": 789,
  ///   "device_id": "550e8400-e29b-41d4-a716-446655440000",
  ///   "fcm_token": "fGcm5jK...muy-largo...xyz123",
  ///   "device_type": "android",
  ///   "device_model": "Samsung Galaxy S21",
  ///   "os_version": "Android 13",
  ///   "app_version": "1.2.0",
  ///   "created_at": "2024-01-12T08:00:00.000000Z",
  ///   "updated_at": "2024-01-18T15:30:00.000000Z",
  ///   "last_active_at": "2024-01-18T15:30:00.000000Z"
  /// }
  /// ```
  ///
  /// **Uso típico:**
  /// ```dart
  /// // Obtener información del usuario móvil actual
  /// Future<MobileUser> getMobileUserInfo() async {
  ///   final response = await dio.get('/mobile-users/me');
  ///   return MobileUser.fromJson(response.data);
  /// }
  ///
  /// // Al iniciar sesión
  /// final authResponse = await authService.login(email, password);
  /// if (authResponse.mobileUser != null) {
  ///   final mobileUser = authResponse.mobileUser!;
  ///   print('Device: ${mobileUser.deviceModel}');
  ///   print('App version: ${mobileUser.appVersion}');
  /// }
  /// ```
  ///
  /// **Verificación de versión de app al inicio:**
  /// ```dart
  /// Future<void> checkAppVersionOnStartup() async {
  ///   final mobileUser = await getMobileUserInfo();
  ///   final currentVersion = await getAppVersion();
  ///
  ///   if (mobileUser.appVersion != currentVersion) {
  ///     // Versión en backend desactualizada → actualizar
  ///     await updateMobileUserInfo(appVersion: currentVersion);
  ///   }
  /// }
  /// ```
  factory MobileUser.fromJson(Map<String, dynamic> json) {
    return MobileUser(
      mobileUserId: json['mobile_user_id'] as int,
      deviceId: json['device_id'] as String,
      fcmToken: json['fcm_token'] as String?,
      deviceType: json['device_type'] as String,
      deviceModel: json['device_model'] as String?,
      osVersion: json['os_version'] as String?,
      appVersion: json['app_version'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      lastActiveAt: json['last_active_at'] != null ? DateTime.parse(json['last_active_at'] as String) : null,
    );
  }

  /// Convierte el modelo [MobileUser] a un mapa JSON.
  ///
  /// Serializa la información del usuario móvil a formato JSON para:
  /// - Enviarla al backend en actualizaciones
  /// - Persistirla localmente si es necesario
  /// - Logging/debugging
  ///
  /// **Mapeo Dart → JSON:**
  /// ```
  /// Dart (camelCase)          →  JSON (snake_case)
  /// ────────────────────────────────────────────────────
  /// mobileUserId              →  mobile_user_id
  /// deviceId                  →  device_id
  /// fcmToken                  →  fcm_token
  /// deviceType                →  device_type
  /// deviceModel               →  device_model
  /// osVersion                 →  os_version
  /// appVersion                →  app_version
  /// createdAt                 →  created_at (ISO 8601)
  /// updatedAt                 →  updated_at (ISO 8601)
  /// lastActiveAt              →  last_active_at (ISO 8601)
  /// ```
  ///
  /// **Manejo de fechas:**
  /// ```dart
  /// createdAt.toIso8601String()    // DateTime → "2024-01-12T08:00:00.000Z"
  /// lastActiveAt?.toIso8601String() // DateTime? → "2024-..." o null
  /// ```
  ///
  /// **Ejemplo de salida JSON:**
  /// ```json
  /// {
  ///   "mobile_user_id": 789,
  ///   "device_id": "550e8400-e29b-41d4-a716-446655440000",
  ///   "fcm_token": "fGcm5jK...xyz123",
  ///   "device_type": "android",
  ///   "device_model": "Samsung Galaxy S21",
  ///   "os_version": "Android 13",
  ///   "app_version": "1.2.0",
  ///   "created_at": "2024-01-12T08:00:00.000Z",
  ///   "updated_at": "2024-01-18T15:30:00.000Z",
  ///   "last_active_at": "2024-01-18T15:30:00.000Z"
  /// }
  /// ```
  ///
  /// **Uso típico (actualización de información):**
  /// ```dart
  /// // Actualizar información del dispositivo al iniciar app
  /// Future<void> updateMobileUserInfo() async {
  ///   // Obtener información actual
  ///   final deviceInfo = await getDeviceInfo();
  ///   final fcmToken = await FirebaseMessaging.instance.getToken();
  ///   final packageInfo = await PackageInfo.fromPlatform();
  ///
  ///   // Crear objeto actualizado (nota: solo enviar campos a actualizar)
  ///   final updateData = {
  ///     'fcm_token': fcmToken,
  ///     'device_model': deviceInfo.model,
  ///     'os_version': deviceInfo.osVersion,
  ///     'app_version': packageInfo.version,
  ///   };
  ///
  ///   // Enviar al backend
  ///   await dio.put('/mobile-users/me', data: updateData);
  /// }
  /// ```
  ///
  /// **Actualización del FCM token:**
  /// ```dart
  /// // Escuchar renovación de token FCM
  /// FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
  ///   // Actualizar solo el token
  ///   await dio.patch('/mobile-users/me', data: {
  ///     'fcm_token': newToken,
  ///   });
  /// });
  /// ```
  ///
  /// **Registro inicial en primera instalación:**
  /// ```dart
  /// Future<void> registerMobileUser() async {
  ///   final deviceInfo = await getDeviceInfo();
  ///   final fcmToken = await FirebaseMessaging.instance.getToken();
  ///   final packageInfo = await PackageInfo.fromPlatform();
  ///
  ///   final data = {
  ///     'device_id': deviceInfo.id,
  ///     'device_type': Platform.isAndroid ? 'android' : 'ios',
  ///     'device_model': deviceInfo.model,
  ///     'os_version': deviceInfo.osVersion,
  ///     'app_version': packageInfo.version,
  ///     'fcm_token': fcmToken,
  ///   };
  ///
  ///   await dio.post('/mobile-users', data: data);
  /// }
  /// ```
  Map<String, dynamic> toJson() {
    return {
      'mobile_user_id': mobileUserId,
      'device_id': deviceId,
      'fcm_token': fcmToken,
      'device_type': deviceType,
      'device_model': deviceModel,
      'os_version': osVersion,
      'app_version': appVersion,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'last_active_at': lastActiveAt?.toIso8601String(),
    };
  }
}
