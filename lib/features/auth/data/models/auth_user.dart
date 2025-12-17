// ============================================================================
// CETAM - Centro Tecnológico de Análisis y Modelado
// ============================================================================
// Proyecto:        Order QR Mobile App
// Archivo:         auth_user.dart
// Descripción:     Modelo de datos del usuario autenticado
// Autor:           CETAM Development Team
// Fecha creación:  2024-01-10
// Última modificación: 2024-01-18
// Versión:         2.2.0
// ============================================================================
// Changelog:
// - 2024-01-10: Creación inicial del modelo AuthUser con campos básicos
// - 2024-01-16: Agregado soporte para Google Sign-In (googleId, profilePhotoUrl)
// - 2024-01-18: Añadidos campos de device tracking (currentDeviceId, deviceLinkedAt)
// ============================================================================

/// Modelo de datos que representa un usuario autenticado en la aplicación.
///
/// Este modelo encapsula toda la información del usuario que ha iniciado sesión
/// exitosamente. Soporta dos métodos de autenticación: email/password tradicional
/// y Google Sign-In (OAuth).
///
/// **Tipos de usuarios soportados:**
///
/// 1. **Usuario Email/Password:**
///    ```dart
///    AuthUser(
///      userId: 123,
///      email: "user@example.com",
///      name: "Juan Pérez",
///      emailVerified: true,
///      currentDeviceId: "device-uuid-12345",
///      createdAt: DateTime(2024, 1, 10),
///      // googleId: null (no es usuario de Google)
///    )
///    ```
///
/// 2. **Usuario Google Sign-In:**
///    ```dart
///    AuthUser(
///      userId: 456,
///      email: "user@gmail.com",
///      name: "María López",
///      googleId: "google-user-id-67890",
///      profilePhotoUrl: "https://lh3.googleusercontent.com/...",
///      emailVerified: true,  // Google verifica automáticamente
///      createdAt: DateTime(2024, 1, 15),
///    )
///    ```
///
/// **Flujo de datos del usuario:**
/// ```
/// [Backend API]
///      ↓ JSON
/// AuthResponse { user: {...} }
///      ↓ fromJson()
/// AuthUser (objeto Dart)
///      ↓ toJson()
/// SecureStorage (persistencia local)
///      ↓ fromJson()
/// AuthUser (restauración de sesión)
///      ↓
/// [Provider/UI]
/// ```
///
/// **Relación con otros modelos:**
/// - Contenido dentro de [AuthResponse] cuando login/registro es exitoso
/// - Usado en [AuthProvider] para mantener estado del usuario autenticado
/// - Persistido en [SecureStorageService] para mantener sesión
/// - Usado en [AuthService] para operaciones de autenticación
///
/// **Device Tracking (Seguridad):**
/// La app implementa validación de dispositivo para prevenir accesos no autorizados:
/// - Cada usuario puede estar vinculado a UN SOLO dispositivo a la vez
/// - [currentDeviceId] almacena el UUID del dispositivo actual autorizado
/// - Si el usuario intenta login desde otro dispositivo → requiere verificación
/// - [deviceLinkedAt] registra cuándo se vinculó el dispositivo actual
///
/// **Verificación de email:**
/// - [emailVerified] indica si el email ha sido verificado
/// - Usuarios con email NO verificado tienen funcionalidad limitada
/// - Usuarios de Google tienen automáticamente emailVerified = true
///
/// **Getters de conveniencia:**
/// - [isDeviceLinked]: Verifica si el usuario tiene dispositivo vinculado
/// - [isGoogleUser]: Verifica si es usuario de Google Sign-In
/// - [displayName]: Retorna nombre o fallback a parte local del email
///
/// **Uso en Provider (ejemplo):**
/// ```dart
/// class AuthProvider extends ChangeNotifier {
///   AuthUser? _user;
///
///   AuthUser? get user => _user;
///   bool get isAuthenticated => _user != null;
///   bool get needsEmailVerification => _user?.emailVerified == false;
///
///   Future<void> login(String email, String password) async {
///     final response = await authService.login(email, password);
///     if (response.success && response.user != null) {
///       _user = response.user;
///       await _persistUser(response.user!);
///       notifyListeners();
///     }
///   }
///
///   Future<void> _persistUser(AuthUser user) async {
///     await secureStorage.write(
///       key: 'user_data',
///       value: jsonEncode(user.toJson()),
///     );
///   }
/// }
/// ```
///
/// **Persistencia y restauración:**
/// ```dart
/// // Guardar después de login
/// final userJson = jsonEncode(authResponse.user!.toJson());
/// await SecureStorageService.instance.write(
///   key: 'user_data',
///   value: userJson,
/// );
///
/// // Restaurar al iniciar app
/// final userJson = await SecureStorageService.instance.read(key: 'user_data');
/// if (userJson != null) {
///   final userData = jsonDecode(userJson);
///   final user = AuthUser.fromJson(userData);
///   print('Sesión restaurada: ${user.email}');
/// }
/// ```
///
/// **Inmutabilidad:**
/// Este modelo es inmutable (todos los campos `final`). Para modificar valores,
/// use el método [copyWith] que crea una nueva instancia con los cambios deseados.
///
/// **Formato JSON esperado del servidor:**
/// ```json
/// {
///   "user_id": 123,
///   "name": "Juan Pérez",
///   "email": "user@example.com",
///   "profile_photo_url": null,
///   "google_id": null,
///   "email_verified": true,
///   "current_device_id": "device-uuid-12345",
///   "device_linked_at": "2024-01-15T10:30:00Z",
///   "created_at": "2024-01-10T08:00:00Z"
/// }
/// ```
///
/// **Ver también:**
/// - [AuthResponse] - Respuesta que contiene este usuario
/// - [AuthService] - Servicio que obtiene datos del usuario
/// - [AuthProvider] - Provider que mantiene el estado del usuario
/// - [SecureStorageService] - Donde se persiste el usuario
class AuthUser {
  /// ID único del usuario en la base de datos del backend.
  ///
  /// Este es el identificador primario del usuario en el sistema. Se usa para:
  /// - Identificar al usuario en todas las operaciones de API
  /// - Vincular órdenes al usuario
  /// - Asociar mensajes de chat al usuario
  /// - Tracking de dispositivos del usuario
  ///
  /// **Tipo:** `int` (no nullable - siempre debe existir)
  ///
  /// **Fuente en JSON:**
  /// - Campo `user_id` (preferido)
  /// - Campo `id` (alternativo/fallback)
  ///
  /// **Ejemplo:**
  /// ```dart
  /// print('Usuario ID: ${user.userId}');  // 123
  ///
  /// // Usar en peticiones API
  /// final response = await dio.get('/users/${user.userId}/orders');
  /// ```
  final int userId;

  /// Nombre completo del usuario.
  ///
  /// **Opcionalidad:** Este campo es OPCIONAL y puede ser `null`.
  ///
  /// **Casos donde puede ser null:**
  /// - Usuario se registró solo con email (sin proporcionar nombre)
  /// - Backend no requiere nombre obligatorio en registro
  /// - Datos antiguos migrados sin nombre
  ///
  /// **Recomendación:**
  /// Para mostrar en UI, use el getter [displayName] en lugar de acceder
  /// directamente a este campo. [displayName] proporciona un fallback
  /// inteligente cuando el nombre es null.
  ///
  /// **Ejemplo:**
  /// ```dart
  /// // ❌ NO recomendado (puede ser null)
  /// Text(user.name ?? 'Usuario');
  ///
  /// // ✅ Recomendado (siempre tiene valor)
  /// Text(user.displayName);  // "Juan" o "user" (parte local del email)
  /// ```
  final String? name; // OPCIONAL - puede ser null

  /// Email del usuario (identificador de autenticación).
  ///
  /// Este campo es el identificador principal para login. Es único en el
  /// sistema y se usa como username para autenticación.
  ///
  /// **Características:**
  /// - REQUERIDO (no puede ser null)
  /// - Único en la base de datos (constraint)
  /// - Validado con formato email estándar
  /// - Case-insensitive en la base de datos
  ///
  /// **Validación:**
  /// ```dart
  /// // En formularios, usar validación
  /// String? validateEmail(String? value) {
  ///   if (value == null || value.isEmpty) {
  ///     return 'Email requerido';
  ///   }
  ///   final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
  ///   if (!emailRegex.hasMatch(value)) {
  ///     return 'Email inválido';
  ///   }
  ///   return null;
  /// }
  /// ```
  ///
  /// **Uso:**
  /// ```dart
  /// // Login
  /// await authService.login(user.email, password);
  ///
  /// // Mostrar en UI
  /// Text('Cuenta: ${user.email}');
  ///
  /// // Extraer parte local (antes de @)
  /// final localPart = user.email.split('@')[0];  // "user" de "user@example.com"
  /// ```
  final String email;

  /// URL de la foto de perfil del usuario.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// **Presente cuando:**
  /// - Usuario se autenticó con Google Sign-In (Google proporciona foto automáticamente)
  /// - Usuario subió foto de perfil personalizada (funcionalidad futura)
  ///
  /// **Ausente (null) cuando:**
  /// - Usuario se registró con email/password (método tradicional)
  /// - Usuario de Google no tiene foto de perfil configurada
  ///
  /// **Formato típico (Google):**
  /// ```
  /// https://lh3.googleusercontent.com/a/ACg8ocKj7X...=s96-c
  /// ```
  ///
  /// **Uso en UI:**
  /// ```dart
  /// // CircleAvatar con fallback
  /// CircleAvatar(
  ///   backgroundImage: user.profilePhotoUrl != null
  ///       ? NetworkImage(user.profilePhotoUrl!)
  ///       : null,
  ///   child: user.profilePhotoUrl == null
  ///       ? Text(user.displayName[0].toUpperCase())  // Primera letra del nombre
  ///       : null,
  /// )
  /// ```
  ///
  /// **Consideraciones de seguridad:**
  /// - URLs de Google son seguras y confiables
  /// - Para URLs custom, validar origen antes de cargar
  /// - Usar cached_network_image para mejor rendimiento
  final String? profilePhotoUrl;

  /// ID único del usuario en Google (para Google Sign-In).
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// **Presente cuando:**
  /// - Usuario se autenticó mediante Google Sign-In (OAuth)
  /// - Backend vinculó cuenta existente con Google
  ///
  /// **Ausente (null) cuando:**
  /// - Usuario se registró/autenticó con email/password tradicional
  ///
  /// **Formato:**
  /// String alfanumérico largo único de Google
  /// Ejemplo: `"110123456789012345678"`
  ///
  /// **Uso:**
  /// Este campo permite al backend:
  /// - Identificar al usuario en la plataforma de Google
  /// - Vincular la cuenta local con la cuenta de Google
  /// - Permitir login futuro con Google sin password
  ///
  /// **Verificación de tipo de usuario:**
  /// ```dart
  /// if (user.isGoogleUser) {
  ///   print('Usuario autenticado con Google');
  ///   print('Google ID: ${user.googleId}');
  ///   // No requiere password, puede hacer re-auth con Google
  /// } else {
  ///   print('Usuario autenticado con email/password');
  ///   // Requiere password para operaciones sensibles
  /// }
  /// ```
  ///
  /// **Ver también:** [isGoogleUser] - Getter de conveniencia para verificar tipo
  final String? googleId;

  /// Indica si el email del usuario ha sido verificado.
  ///
  /// **Importancia:**
  /// Este campo controla el acceso a funcionalidades de la app. Usuarios con
  /// email NO verificado tienen acceso limitado hasta completar verificación.
  ///
  /// **Valores:**
  /// - `true`: Email verificado → acceso completo
  /// - `false`: Email NO verificado → acceso limitado
  ///
  /// **Flujo de verificación:**
  /// ```
  /// 1. Usuario se registra con email/password
  ///    → emailVerified = false
  ///    ↓
  /// 2. Backend envía email con link de verificación
  ///    ↓
  /// 3. Usuario clickea link en su email
  ///    ↓
  /// 4. Backend marca email como verificado
  ///    → emailVerified = true
  ///    ↓
  /// 5. Usuario puede hacer login normalmente
  /// ```
  ///
  /// **Casos especiales:**
  /// - **Google Sign-In:** SIEMPRE `true` (Google verifica emails automáticamente)
  /// - **Admins:** Pueden marcar manualmente como verificado
  ///
  /// **Control de acceso en UI:**
  /// ```dart
  /// if (!user.emailVerified) {
  ///   // Redirigir a pantalla de verificación
  ///   Navigator.pushReplacementNamed(context, '/verify-email');
  ///   return;
  /// }
  ///
  /// // Usuario verificado → acceso completo
  /// Navigator.pushReplacementNamed(context, '/home');
  /// ```
  ///
  /// **Parseo desde JSON:**
  /// El campo soporta dos formatos del backend:
  /// - `email_verified` (booleano directo)
  /// - `email_verified_at` (timestamp, null si no verificado)
  final bool emailVerified;

  /// UUID del dispositivo actualmente vinculado al usuario.
  ///
  /// **Propósito:** Seguridad mediante validación de dispositivo único.
  ///
  /// La aplicación implementa una política de "un dispositivo por usuario" para
  /// prevenir accesos no autorizados. Este campo almacena el identificador único
  /// del dispositivo autorizado.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// **Presente cuando:**
  /// - Usuario completó login y vinculó su dispositivo
  /// - Usuario aprobó cambio de dispositivo
  ///
  /// **Ausente (null) cuando:**
  /// - Usuario recién registrado (aún no vincula dispositivo)
  /// - Usuario desvinculó su dispositivo
  ///
  /// **Formato:**
  /// UUID v4 o identificador único del dispositivo
  /// Ejemplo: `"550e8400-e29b-41d4-a716-446655440000"`
  ///
  /// **Flujo de vinculación de dispositivo:**
  /// ```
  /// 1. Usuario hace login desde dispositivo A
  ///    → currentDeviceId = "uuid-device-A"
  ///    ↓
  /// 2. Usuario intenta login desde dispositivo B
  ///    → Backend detecta deviceId diferente
  ///    ↓
  /// 3. Backend envía código de verificación por email
  ///    ↓
  /// 4. Usuario ingresa código en dispositivo B
  ///    ↓
  /// 5. Backend actualiza: currentDeviceId = "uuid-device-B"
  ///    ↓
  /// 6. Dispositivo A queda desautorizado (debe repetir proceso)
  /// ```
  ///
  /// **Obtención del device ID:**
  /// ```dart
  /// import 'package:device_info_plus/device_info_plus.dart';
  ///
  /// Future<String> getDeviceId() async {
  ///   final deviceInfo = DeviceInfoPlugin();
  ///   if (Platform.isAndroid) {
  ///     final androidInfo = await deviceInfo.androidInfo;
  ///     return androidInfo.id;  // Android ID único
  ///   } else if (Platform.isIOS) {
  ///     final iosInfo = await deviceInfo.iosInfo;
  ///     return iosInfo.identifierForVendor ?? '';  // iOS Vendor ID
  ///   }
  ///   return '';
  /// }
  /// ```
  ///
  /// **Verificación en login:**
  /// ```dart
  /// final currentDeviceId = await getDeviceId();
  /// if (user.currentDeviceId != null && user.currentDeviceId != currentDeviceId) {
  ///   // Dispositivo diferente detectado → requiere verificación
  ///   print('Login desde nuevo dispositivo detectado');
  /// }
  /// ```
  ///
  /// **Ver también:**
  /// - [isDeviceLinked] - Getter para verificar si hay dispositivo vinculado
  /// - [deviceLinkedAt] - Cuándo se vinculó el dispositivo actual
  final String? currentDeviceId;

  /// Fecha y hora en que se vinculó el dispositivo actual.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// Este campo registra el momento exacto en que el usuario vinculó su
  /// dispositivo actual. Es útil para:
  /// - Auditoría de seguridad
  /// - Detectar patrones de uso sospechosos
  /// - Mostrar al usuario cuándo autorizó el dispositivo
  ///
  /// **Presente cuando:**
  /// - [currentDeviceId] no es null (hay dispositivo vinculado)
  ///
  /// **Ausente (null) cuando:**
  /// - [currentDeviceId] es null (sin dispositivo vinculado)
  /// - Registro antiguo sin tracking de fecha (migración)
  ///
  /// **Uso en seguridad:**
  /// ```dart
  /// if (user.deviceLinkedAt != null) {
  ///   final daysSinceLinked = DateTime.now().difference(user.deviceLinkedAt!).inDays;
  ///
  ///   if (daysSinceLinked > 90) {
  ///     // Dispositivo vinculado hace más de 90 días → sugerir reverificación
  ///     showDialog(
  ///       context: context,
  ///       builder: (_) => AlertDialog(
  ///         title: Text('Verificación de seguridad'),
  ///         content: Text('Tu dispositivo fue vinculado hace $daysSinceLinked días. '
  ///                      'Por seguridad, recomendamos reverificar.'),
  ///       ),
  ///     );
  ///   }
  /// }
  /// ```
  ///
  /// **Mostrar al usuario:**
  /// ```dart
  /// // En pantalla de configuración de seguridad
  /// ListTile(
  ///   title: Text('Dispositivo actual'),
  ///   subtitle: user.deviceLinkedAt != null
  ///       ? Text('Vinculado el ${DateFormat('dd/MM/yyyy').format(user.deviceLinkedAt!)}')
  ///       : Text('Sin dispositivo vinculado'),
  /// )
  /// ```
  final DateTime? deviceLinkedAt;

  /// Fecha y hora de creación de la cuenta del usuario.
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// Registra cuándo el usuario se registró en el sistema. Útil para:
  /// - Mostrar "Miembro desde..." en perfil
  /// - Estadísticas de crecimiento de usuarios
  /// - Identificar cuentas antiguas vs nuevas
  ///
  /// **Presente cuando:**
  /// - Backend incluye el campo en la respuesta
  ///
  /// **Ausente (null) cuando:**
  /// - Backend no envía el campo (optimización de respuesta)
  /// - Datos antiguos sin este campo (migración)
  ///
  /// **Formato en JSON:**
  /// ISO 8601 UTC: `"2024-01-10T08:00:00.000000Z"`
  ///
  /// **Ejemplo de uso:**
  /// ```dart
  /// if (user.createdAt != null) {
  ///   final accountAge = DateTime.now().difference(user.createdAt!);
  ///   final daysSinceCreation = accountAge.inDays;
  ///
  ///   print('Cuenta creada hace $daysSinceCreation días');
  ///
  ///   // Mostrar badge para usuarios nuevos
  ///   if (daysSinceCreation < 7) {
  ///     showNewUserBadge();
  ///   }
  /// }
  /// ```
  final DateTime? createdAt; // OPCIONAL - puede ser null en algunos casos

  /// Constructor del modelo [AuthUser].
  ///
  /// Crea una instancia inmutable del usuario autenticado con los valores
  /// proporcionados.
  ///
  /// **Parámetros requeridos:**
  /// - [userId]: ID único del usuario (no puede ser null)
  /// - [email]: Email del usuario (no puede ser null)
  /// - [emailVerified]: Estado de verificación del email (no puede ser null)
  ///
  /// **Parámetros opcionales:**
  /// - [name]: Nombre completo del usuario
  /// - [profilePhotoUrl]: URL de la foto de perfil
  /// - [googleId]: ID de Google si es usuario OAuth
  /// - [currentDeviceId]: UUID del dispositivo vinculado
  /// - [deviceLinkedAt]: Fecha de vinculación del dispositivo
  /// - [createdAt]: Fecha de creación de la cuenta
  ///
  /// **Ejemplo de uso directo:**
  /// ```dart
  /// final user = AuthUser(
  ///   userId: 123,
  ///   email: 'user@example.com',
  ///   name: 'Juan Pérez',
  ///   emailVerified: true,
  ///   currentDeviceId: 'device-uuid-12345',
  /// );
  /// ```
  ///
  /// **Nota:** En la práctica, casi siempre se usa el factory [fromJson] en lugar
  /// del constructor directo, ya que los datos vienen del servidor en JSON.
  AuthUser({
    required this.userId,
    this.name, // OPCIONAL
    required this.email,
    this.profilePhotoUrl,
    this.googleId,
    required this.emailVerified,
    this.currentDeviceId,
    this.deviceLinkedAt,
    this.createdAt,
  });

  /// Factory constructor para crear un [AuthUser] desde JSON.
  ///
  /// Parsea la respuesta JSON del servidor y crea una instancia del modelo
  /// con todos los campos mapeados correctamente. Maneja múltiples variantes
  /// de nombres de campos para compatibilidad con diferentes endpoints del backend.
  ///
  /// **Mapeo de campos JSON → Dart:**
  /// ```
  /// JSON (snake_case)              →  Dart (camelCase)
  /// ─────────────────────────────────────────────────────────
  /// user_id | id                   →  userId
  /// name                           →  name
  /// email                          →  email
  /// profile_photo_url              →  profilePhotoUrl
  /// google_id                      →  googleId
  /// email_verified | email_verified_at  →  emailVerified (bool)
  /// current_device_id | device_id  →  currentDeviceId
  /// device_linked_at (ISO 8601)    →  deviceLinkedAt (DateTime)
  /// created_at (ISO 8601)          →  createdAt (DateTime)
  /// ```
  ///
  /// **Manejo de campos alternativos:**
  /// - `userId`: Intenta `user_id` primero, luego `id` como fallback
  /// - `email`: Usa campo `email`, o string vacío si ausente (default seguro)
  /// - `emailVerified`: Intenta campo booleano `email_verified`, o verifica
  ///   si existe timestamp `email_verified_at` (Laravel Sanctum compatibility)
  /// - `currentDeviceId`: Intenta `current_device_id` primero, luego `device_id`
  ///
  /// **Parseo especial de fechas:**
  /// ```dart
  /// // ISO 8601 string → DateTime
  /// json['device_linked_at'] != null
  ///   ? DateTime.parse(json['device_linked_at'])
  ///   : null
  /// ```
  ///
  /// **Ejemplo JSON de entrada (usuario email/password):**
  /// ```json
  /// {
  ///   "user_id": 123,
  ///   "name": "Juan Pérez",
  ///   "email": "user@example.com",
  ///   "profile_photo_url": null,
  ///   "google_id": null,
  ///   "email_verified": true,
  ///   "current_device_id": "device-uuid-12345",
  ///   "device_linked_at": "2024-01-15T10:30:00.000000Z",
  ///   "created_at": "2024-01-10T08:00:00.000000Z"
  /// }
  /// ```
  ///
  /// **Ejemplo JSON de entrada (usuario Google):**
  /// ```json
  /// {
  ///   "id": 456,
  ///   "name": "María López",
  ///   "email": "maria@gmail.com",
  ///   "profile_photo_url": "https://lh3.googleusercontent.com/...",
  ///   "google_id": "110123456789012345678",
  ///   "email_verified_at": "2024-01-15T10:30:00Z",
  ///   "device_id": null,
  ///   "created_at": "2024-01-15T10:30:00Z"
  /// }
  /// ```
  ///
  /// **Uso típico:**
  /// ```dart
  /// // En AuthService
  /// Future<AuthUser> getCurrentUser() async {
  ///   final response = await dio.get('/auth/user');
  ///   return AuthUser.fromJson(response.data);
  /// }
  ///
  /// // En AuthResponse
  /// factory AuthResponse.fromJson(Map<String, dynamic> json) {
  ///   return AuthResponse(
  ///     user: json['user'] != null ? AuthUser.fromJson(json['user']) : null,
  ///     // ... otros campos
  ///   );
  /// }
  ///
  /// // Restaurar desde storage
  /// final userJson = await secureStorage.read(key: 'user_data');
  /// if (userJson != null) {
  ///   final userData = jsonDecode(userJson);
  ///   final user = AuthUser.fromJson(userData);
  /// }
  /// ```
  ///
  /// **Consideraciones de null-safety:**
  /// - Campos opcionales retornan `null` si ausentes en JSON
  /// - Campo `email` usa string vacío como fallback (nunca null)
  /// - Campo `emailVerified` usa lógica OR para dos posibles fuentes
  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      userId: json['user_id'] ?? json['id'],
      name: json['name'], // Puede ser null
      email: json['email'] ?? '',
      profilePhotoUrl: json['profile_photo_url'],
      googleId: json['google_id'],
      emailVerified: json['email_verified'] ?? (json['email_verified_at'] != null),
      currentDeviceId: json['current_device_id'] ?? json['device_id'],
      deviceLinkedAt: json['device_linked_at'] != null ? DateTime.parse(json['device_linked_at']) : null,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
    );
  }

  /// Convierte el modelo [AuthUser] a un mapa JSON.
  ///
  /// Serializa el usuario a formato JSON para:
  /// - Persistirlo en [SecureStorageService]
  /// - Enviarlo en peticiones API (poco común)
  /// - Logging/debugging
  ///
  /// **Mapeo Dart → JSON:**
  /// ```
  /// Dart (camelCase)         →  JSON (snake_case)
  /// ─────────────────────────────────────────────
  /// userId                   →  user_id
  /// name                     →  name
  /// email                    →  email
  /// profilePhotoUrl          →  profile_photo_url
  /// googleId                 →  google_id
  /// emailVerified            →  email_verified
  /// currentDeviceId          →  current_device_id
  /// deviceLinkedAt           →  device_linked_at (ISO 8601)
  /// createdAt                →  created_at (ISO 8601)
  /// ```
  ///
  /// **Manejo de fechas:**
  /// ```dart
  /// deviceLinkedAt?.toIso8601String()  // DateTime → "2024-01-15T10:30:00.000Z"
  /// ```
  /// Si el DateTime es null, se guarda null en JSON.
  ///
  /// **Uso típico (persistencia):**
  /// ```dart
  /// // Guardar usuario en SecureStorage después de login
  /// Future<void> saveUser(AuthUser user) async {
  ///   final userJson = jsonEncode(user.toJson());
  ///   await SecureStorageService.instance.write(
  ///     key: 'user_data',
  ///     value: userJson,
  ///   );
  /// }
  ///
  /// // Resultado:
  /// // {
  /// //   "user_id": 123,
  /// //   "name": "Juan Pérez",
  /// //   "email": "user@example.com",
  /// //   ...
  /// // }
  /// ```
  ///
  /// **Ejemplo de salida JSON:**
  /// ```json
  /// {
  ///   "user_id": 123,
  ///   "name": "Juan Pérez",
  ///   "email": "user@example.com",
  ///   "profile_photo_url": null,
  ///   "google_id": null,
  ///   "email_verified": true,
  ///   "current_device_id": "device-uuid-12345",
  ///   "device_linked_at": "2024-01-15T10:30:00.000Z",
  ///   "created_at": "2024-01-10T08:00:00.000Z"
  /// }
  /// ```
  ///
  /// **Nota sobre valores null:**
  /// Los campos opcionales se serializan como `null` explícitamente en el JSON.
  /// Esto es correcto y permite al backend/storage distinguir entre "sin valor"
  /// vs "campo ausente".
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'name': name,
      'email': email,
      'profile_photo_url': profilePhotoUrl,
      'google_id': googleId,
      'email_verified': emailVerified,
      'current_device_id': currentDeviceId,
      'device_linked_at': deviceLinkedAt?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
    };
  }

  /// Indica si el usuario tiene un dispositivo vinculado.
  ///
  /// **Retorna:**
  /// - `true`: Si [currentDeviceId] no es null (hay dispositivo vinculado)
  /// - `false`: Si [currentDeviceId] es null (sin dispositivo vinculado)
  ///
  /// **Uso:**
  /// ```dart
  /// if (user.isDeviceLinked) {
  ///   print('Dispositivo vinculado: ${user.currentDeviceId}');
  ///   print('Vinculado el: ${user.deviceLinkedAt}');
  /// } else {
  ///   print('No hay dispositivo vinculado. Iniciar proceso de vinculación.');
  /// }
  /// ```
  ///
  /// **Control de acceso:**
  /// ```dart
  /// // Requerir dispositivo vinculado para funciones sensibles
  /// if (!user.isDeviceLinked) {
  ///   showDialog(
  ///     context: context,
  ///     builder: (_) => AlertDialog(
  ///       title: Text('Dispositivo no vinculado'),
  ///       content: Text('Debes vincular tu dispositivo para acceder a esta función'),
  ///     ),
  ///   );
  ///   return;
  /// }
  /// ```
  bool get isDeviceLinked => currentDeviceId != null;

  /// Indica si el usuario se autenticó mediante Google Sign-In.
  ///
  /// **Retorna:**
  /// - `true`: Si [googleId] no es null (es usuario de Google)
  /// - `false`: Si [googleId] es null (usuario email/password)
  ///
  /// **Uso:**
  /// ```dart
  /// if (user.isGoogleUser) {
  ///   print('Usuario de Google: ${user.email}');
  ///   print('Google ID: ${user.googleId}');
  ///   print('Foto de perfil: ${user.profilePhotoUrl}');
  ///   // NO requiere gestión de password
  /// } else {
  ///   print('Usuario tradicional: ${user.email}');
  ///   // Requiere gestión de password (cambiar, recuperar, etc.)
  /// }
  /// ```
  ///
  /// **UI condicional:**
  /// ```dart
  /// // En pantalla de configuración
  /// if (!user.isGoogleUser) {
  ///   ListTile(
  ///     title: Text('Cambiar contraseña'),
  ///     onTap: () => Navigator.pushNamed(context, '/change-password'),
  ///   );
  /// } else {
  ///   ListTile(
  ///     title: Text('Cuenta de Google'),
  ///     subtitle: Text('Gestiona tu contraseña en Google'),
  ///   );
  /// }
  /// ```
  ///
  /// **Seguridad:**
  /// ```dart
  /// // Re-autenticación para operaciones sensibles
  /// Future<void> deleteAccount() async {
  ///   if (user.isGoogleUser) {
  ///     // Re-auth con Google
  ///     await googleSignIn.signIn();
  ///   } else {
  ///     // Re-auth con password
  ///     final password = await showPasswordDialog();
  ///     await authService.verifyPassword(password);
  ///   }
  ///   // Proceder con eliminación
  /// }
  /// ```
  bool get isGoogleUser => googleId != null;

  /// Obtiene el nombre para mostrar en la UI.
  ///
  /// Proporciona un valor seguro para mostrar al usuario, con fallback
  /// inteligente cuando el campo [name] es null.
  ///
  /// **Lógica:**
  /// - Si [name] existe → retorna [name]
  /// - Si [name] es null → retorna parte local del [email] (antes de @)
  ///
  /// **Ejemplos:**
  /// ```dart
  /// // Usuario con nombre
  /// final user1 = AuthUser(
  ///   userId: 1,
  ///   email: 'juan@example.com',
  ///   name: 'Juan Pérez',
  ///   emailVerified: true,
  /// );
  /// print(user1.displayName);  // "Juan Pérez"
  ///
  /// // Usuario sin nombre
  /// final user2 = AuthUser(
  ///   userId: 2,
  ///   email: 'maria.lopez@gmail.com',
  ///   name: null,  // Sin nombre
  ///   emailVerified: true,
  /// );
  /// print(user2.displayName);  // "maria.lopez" (parte local del email)
  /// ```
  ///
  /// **Uso en UI:**
  /// ```dart
  /// // AppBar
  /// AppBar(
  ///   title: Text('Hola, ${user.displayName}!'),
  /// )
  ///
  /// // Drawer
  /// UserAccountsDrawerHeader(
  ///   accountName: Text(user.displayName),
  ///   accountEmail: Text(user.email),
  /// )
  ///
  /// // Avatar con inicial
  /// CircleAvatar(
  ///   child: Text(user.displayName[0].toUpperCase()),  // Primera letra
  /// )
  /// ```
  ///
  /// **Ventajas:**
  /// - Siempre retorna un valor (nunca null)
  /// - No requiere null-checks en UI
  /// - Proporciona fallback razonable
  String get displayName => name ?? email.split('@')[0];

  /// Crea una copia del usuario con campos modificados.
  ///
  /// Dado que [AuthUser] es inmutable (todos los campos `final`), este método
  /// permite crear una nueva instancia con algunos campos modificados mientras
  /// se mantienen los demás valores originales.
  ///
  /// **Parámetros:**
  /// Todos son opcionales. Solo proporcione los campos que desea modificar.
  /// - [userId]: Nuevo ID del usuario
  /// - [name]: Nuevo nombre
  /// - [email]: Nuevo email
  /// - [profilePhotoUrl]: Nueva URL de foto
  /// - [googleId]: Nuevo Google ID
  /// - [emailVerified]: Nuevo estado de verificación
  /// - [currentDeviceId]: Nuevo device ID
  /// - [deviceLinkedAt]: Nueva fecha de vinculación
  /// - [createdAt]: Nueva fecha de creación
  ///
  /// **Comportamiento:**
  /// - Campos proporcionados → usan el nuevo valor
  /// - Campos omitidos → mantienen valor original
  ///
  /// **Ejemplos de uso:**
  ///
  /// 1. **Actualizar estado de verificación de email:**
  ///    ```dart
  ///    final verifiedUser = user.copyWith(emailVerified: true);
  ///    setState(() {
  ///      _currentUser = verifiedUser;
  ///    });
  ///    ```
  ///
  /// 2. **Vincular dispositivo:**
  ///    ```dart
  ///    final linkedUser = user.copyWith(
  ///      currentDeviceId: 'device-uuid-67890',
  ///      deviceLinkedAt: DateTime.now(),
  ///    );
  ///    await _saveUser(linkedUser);
  ///    ```
  ///
  /// 3. **Actualizar perfil:**
  ///    ```dart
  ///    final updatedUser = user.copyWith(
  ///      name: 'Juan Alberto Pérez',
  ///      profilePhotoUrl: 'https://example.com/new-photo.jpg',
  ///    );
  ///    ```
  ///
  /// 4. **Actualizar solo un campo:**
  ///    ```dart
  ///    // Cambiar solo el nombre, todo lo demás igual
  ///    final renamedUser = user.copyWith(name: 'Nuevo Nombre');
  ///    ```
  ///
  /// **Uso en Provider:**
  /// ```dart
  /// class AuthProvider extends ChangeNotifier {
  ///   AuthUser? _user;
  ///
  ///   Future<void> updateProfile(String newName) async {
  ///     if (_user == null) return;
  ///
  ///     // Actualizar localmente de inmediato (optimistic update)
  ///     _user = _user!.copyWith(name: newName);
  ///     notifyListeners();
  ///
  ///     // Enviar al servidor
  ///     try {
  ///       await authService.updateProfile(newName);
  ///     } catch (e) {
  ///       // Revertir si falla
  ///       _user = _user!.copyWith(name: oldName);
  ///       notifyListeners();
  ///     }
  ///   }
  /// }
  /// ```
  ///
  /// **Importante:**
  /// - Este método NO modifica el objeto original (inmutabilidad)
  /// - Retorna una NUEVA instancia con los cambios
  /// - Ideal para updates optimistas antes de confirmación del servidor
  AuthUser copyWith({
    int? userId,
    String? name,
    String? email,
    String? profilePhotoUrl,
    String? googleId,
    bool? emailVerified,
    String? currentDeviceId,
    DateTime? deviceLinkedAt,
    DateTime? createdAt,
  }) {
    return AuthUser(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      googleId: googleId ?? this.googleId,
      emailVerified: emailVerified ?? this.emailVerified,
      currentDeviceId: currentDeviceId ?? this.currentDeviceId,
      deviceLinkedAt: deviceLinkedAt ?? this.deviceLinkedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
