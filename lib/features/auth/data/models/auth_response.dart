// ============================================================================
// CETAM - Centro Tecnológico de Análisis y Modelado
// ============================================================================
// Proyecto:        Order QR Mobile App
// Archivo:         auth_response.dart
// Descripción:     Modelo de respuesta de autenticación del servidor
// Autor:           CETAM Development Team
// Fecha creación:  2024-01-15
// Última modificación: 2024-01-18
// Versión:         2.1.0
// ============================================================================
// Changelog:
// - 2024-01-15: Creación inicial del modelo AuthResponse con campos básicos
// - 2024-01-17: Añadidos campos requiresEmailVerification y requiresDeviceChange
// - 2024-01-18: Agregados campos userId, requestId y expiresAt para estados intermedios
// ============================================================================

import 'auth_user.dart';

/// Modelo de datos que representa la respuesta del servidor en operaciones de autenticación.
///
/// Este modelo encapsula toda la información que el backend puede devolver
/// durante procesos de autenticación como login, registro, verificación de email,
/// y cambios de dispositivo. Está diseñado para manejar múltiples escenarios:
///
/// **Escenarios de respuesta:**
///
/// 1. **Login exitoso completo:**
///    ```dart
///    AuthResponse(
///      success: true,
///      token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
///      user: AuthUser(...),
///      message: "Login exitoso"
///    )
///    ```
///
/// 2. **Login exitoso pero requiere verificación de email:**
///    ```dart
///    AuthResponse(
///      success: true,
///      requiresEmailVerification: true,
///      userId: 123,
///      message: "Verifica tu email antes de continuar"
///    )
///    ```
///
/// 3. **Login exitoso pero requiere cambio de dispositivo:**
///    ```dart
///    AuthResponse(
///      success: true,
///      requiresDeviceChange: true,
///      userId: 123,
///      requestId: 456,
///      expiresAt: DateTime(2024, 1, 18, 15, 30),
///      message: "Se detectó un nuevo dispositivo"
///    )
///    ```
///
/// 4. **Login fallido:**
///    ```dart
///    AuthResponse(
///      success: false,
///      message: "Credenciales incorrectas"
///    )
///    ```
///
/// 5. **Registro exitoso pendiente verificación:**
///    ```dart
///    AuthResponse(
///      success: true,
///      requiresEmailVerification: true,
///      userId: 789,
///      message: "Cuenta creada. Verifica tu email"
///    )
///    ```
///
/// **Flujo de decisión basado en respuesta:**
/// ```
/// [Respuesta del servidor]
///          |
///          v
///   ┌──────────────┐
///   │ success?     │
///   └──────┬───────┘
///          │
///     ┌────┴────┐
///     │         │
///    NO        SÍ
///     │         │
///     v         v
///   Error   ┌────────────────────────┐
///           │ requiresEmailVerif?    │
///           └────────┬───────────────┘
///                    │
///               ┌────┴────┐
///               │         │
///              SÍ        NO
///               │         │
///               v         v
///         [Pantalla    ┌──────────────────┐
///          Verificar]  │ requiresDevice?  │
///                      └────────┬─────────┘
///                               │
///                          ┌────┴────┐
///                          │         │
///                         SÍ        NO
///                          │         │
///                          v         v
///                    [Pantalla   [Home con
///                     Cambio     token válido]
///                     Dispositivo]
/// ```
///
/// **Campos condicionales según escenario:**
///
/// | Escenario                | token | user | userId | requestId | expiresAt |
/// |--------------------------|-------|------|--------|-----------|-----------|
/// | Login completo           |   ✓   |  ✓   |   -    |     -     |     -     |
/// | Requiere verificación    |   -   |  -   |   ✓    |     -     |     -     |
/// | Requiere cambio device   |   -   |  -   |   ✓    |     ✓     |     ✓     |
/// | Error                    |   -   |  -   |   -    |     -     |     -     |
///
/// **Uso en servicios:**
/// ```dart
/// // En AuthService
/// Future<AuthResponse> login(String email, String password) async {
///   final response = await dio.post('/auth/login', data: {...});
///   final authResponse = AuthResponse.fromJson(response.data);
///
///   if (authResponse.success) {
///     if (authResponse.requiresEmailVerification) {
///       // Navegar a pantalla de verificación
///       return authResponse; // Tiene userId
///     } else if (authResponse.requiresDeviceChange) {
///       // Navegar a pantalla de cambio de dispositivo
///       return authResponse; // Tiene userId, requestId, expiresAt
///     } else {
///       // Login completo exitoso
///       await _secureStorage.write('auth_token', authResponse.token!);
///       await _secureStorage.write('user_data', jsonEncode(authResponse.user!));
///       return authResponse;
///     }
///   } else {
///     throw Exception(authResponse.message ?? 'Error de autenticación');
///   }
/// }
/// ```
///
/// **Relación con otros modelos:**
/// - Depende de [AuthUser] para representar datos completos del usuario autenticado
/// - Es el tipo de retorno de todos los métodos de [AuthService]
/// - Se utiliza en [AuthProvider] para actualizar el estado de autenticación
///
/// **Seguridad:**
/// - El token JWT debe almacenarse en [SecureStorage] inmediatamente
/// - No mantener el token en memoria más tiempo del necesario
/// - El modelo es inmutable para prevenir modificaciones accidentales
///
/// **Formato JSON esperado del servidor:**
/// ```json
/// {
///   "success": true,
///   "message": "Login exitoso",
///   "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
///   "user": {
///     "id": 123,
///     "email": "user@example.com",
///     "name": "Juan Pérez",
///     "email_verified_at": "2024-01-15T10:30:00Z"
///   },
///   "requires_email_verification": false,
///   "requires_device_change": false,
///   "user_id": null,
///   "request_id": null,
///   "expires_at": null
/// }
/// ```
///
/// **Ver también:**
/// - [AuthUser] - Modelo de usuario autenticado
/// - [DeviceChangeRequest] - Modelo para solicitudes de cambio de dispositivo
/// - [AuthService] - Servicio que consume este modelo
/// - [SecureStorageService] - Donde se almacena el token de forma segura
class AuthResponse {
  /// Indica si la operación de autenticación fue exitosa.
  ///
  /// **Valores:**
  /// - `true`: La operación fue exitosa (puede requerir pasos adicionales)
  /// - `false`: La operación falló (ver [message] para detalles del error)
  ///
  /// **Importante:** Un valor `true` NO garantiza que el usuario esté completamente
  /// autenticado. Se deben verificar también [requiresEmailVerification] y
  /// [requiresDeviceChange] para determinar si hay pasos adicionales pendientes.
  ///
  /// **Ejemplos:**
  /// ```dart
  /// if (response.success) {
  ///   if (!response.requiresEmailVerification && !response.requiresDeviceChange) {
  ///     // Usuario completamente autenticado
  ///     print('Token: ${response.token}');
  ///   } else {
  ///     // Pasos adicionales requeridos
  ///     print('Autenticación pendiente: ${response.message}');
  ///   }
  /// } else {
  ///   // Error de autenticación
  ///   print('Error: ${response.message}');
  /// }
  /// ```
  final bool success;

  /// Mensaje descriptivo de la respuesta del servidor.
  ///
  /// Proporciona contexto sobre el resultado de la operación. Puede ser:
  /// - Mensaje de éxito: "Login exitoso", "Registro completado"
  /// - Mensaje de error: "Credenciales incorrectas", "Usuario no encontrado"
  /// - Mensaje de acción requerida: "Verifica tu email", "Aprueba el cambio de dispositivo"
  ///
  /// **Uso:**
  /// Este mensaje debe mostrarse al usuario en la UI para proporcionar feedback
  /// sobre el resultado de la operación.
  ///
  /// **Ejemplo:**
  /// ```dart
  /// if (!response.success) {
  ///   ScaffoldMessenger.of(context).showSnackBar(
  ///     SnackBar(content: Text(response.message ?? 'Error desconocido')),
  ///   );
  /// }
  /// ```
  ///
  /// **Nota:** Es opcional (`null`) pero generalmente siempre presente en respuestas.
  final String? message;

  /// Token JWT de autenticación para realizar peticiones autenticadas.
  ///
  /// Este token se devuelve únicamente cuando la autenticación es exitosa Y completa
  /// (sin verificación de email o cambio de dispositivo pendientes).
  ///
  /// **Formato:** JWT (JSON Web Token) en formato estándar:
  /// ```
  /// eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c
  /// ```
  ///
  /// **Estructura del token:**
  /// - **Header:** Algoritmo y tipo (HS256, JWT)
  /// - **Payload:** Datos del usuario (id, email, permisos, exp)
  /// - **Signature:** Firma criptográfica para validar autenticidad
  ///
  /// **Almacenamiento:**
  /// ```dart
  /// if (response.token != null) {
  ///   await SecureStorageService.instance.write(
  ///     key: 'auth_token',
  ///     value: response.token!,
  ///   );
  /// }
  /// ```
  ///
  /// **Uso en peticiones HTTP:**
  /// ```dart
  /// final dio = Dio();
  /// dio.options.headers['Authorization'] = 'Bearer ${response.token}';
  /// ```
  ///
  /// **Seguridad:**
  /// - NUNCA almacenar en SharedPreferences (inseguro)
  /// - SIEMPRE usar SecureStorage (Keychain/EncryptedPreferences)
  /// - NUNCA exponer en logs o console.print
  /// - Eliminar al hacer logout
  ///
  /// **Presente cuando:**
  /// - `success == true`
  /// - `requiresEmailVerification == false`
  /// - `requiresDeviceChange == false`
  final String? token;

  /// Datos completos del usuario autenticado.
  ///
  /// Este objeto contiene toda la información del usuario como id, email, nombre,
  /// estado de verificación, etc. Solo se incluye cuando la autenticación es
  /// exitosa y completa.
  ///
  /// **Contenido típico:**
  /// ```dart
  /// AuthUser(
  ///   id: 123,
  ///   email: "user@example.com",
  ///   name: "Juan Pérez",
  ///   emailVerifiedAt: DateTime(2024, 1, 15, 10, 30),
  ///   deviceId: "device-uuid-12345",
  ///   createdAt: DateTime(2024, 1, 10),
  ///   updatedAt: DateTime(2024, 1, 15),
  /// )
  /// ```
  ///
  /// **Almacenamiento:**
  /// ```dart
  /// if (response.user != null) {
  ///   final userJson = jsonEncode(response.user!.toJson());
  ///   await SecureStorageService.instance.write(
  ///     key: 'user_data',
  ///     value: userJson,
  ///   );
  /// }
  /// ```
  ///
  /// **Uso en Provider:**
  /// ```dart
  /// class AuthProvider extends ChangeNotifier {
  ///   AuthUser? _user;
  ///
  ///   void setAuthData(AuthResponse response) {
  ///     if (response.user != null) {
  ///       _user = response.user;
  ///       notifyListeners();
  ///     }
  ///   }
  /// }
  /// ```
  ///
  /// **Presente cuando:**
  /// - `success == true`
  /// - `token != null` (autenticación completa)
  final AuthUser? user;

  /// Indica si el usuario debe verificar su email antes de continuar.
  ///
  /// Cuando es `true`, la aplicación debe navegar a la pantalla de verificación
  /// de email en lugar de la pantalla principal. El usuario no puede acceder
  /// a la funcionalidad completa hasta verificar su email.
  ///
  /// **Escenario típico:**
  /// 1. Usuario se registra con email/password
  /// 2. Backend crea cuenta pero NO la marca como verificada
  /// 3. Backend envía email de verificación automáticamente
  /// 4. Backend devuelve `requiresEmailVerification: true`
  /// 5. App muestra pantalla "Verifica tu email"
  /// 6. Usuario clickea link en su email
  /// 7. Backend marca cuenta como verificada
  /// 8. Usuario puede hacer login normalmente
  ///
  /// **Navegación condicional:**
  /// ```dart
  /// if (response.success && response.requiresEmailVerification) {
  ///   Navigator.pushReplacementNamed(
  ///     context,
  ///     '/verify-email',
  ///     arguments: {'userId': response.userId},
  ///   );
  /// }
  /// ```
  ///
  /// **Campos relacionados presentes:**
  /// - [userId]: ID del usuario que debe verificar (SIEMPRE presente si este flag es true)
  /// - [message]: Mensaje para mostrar al usuario ("Verifica tu email...")
  ///
  /// **Default:** `false` (no requiere verificación)
  final bool requiresEmailVerification;

  /// Indica si se detectó un nuevo dispositivo y requiere aprobación.
  ///
  /// Por seguridad, cuando un usuario intenta hacer login desde un dispositivo
  /// diferente al registrado, el sistema requiere aprobación explícita. Esto
  /// previene accesos no autorizados.
  ///
  /// **Flujo de cambio de dispositivo:**
  /// ```
  /// 1. Usuario intenta login desde nuevo dispositivo
  ///    ↓
  /// 2. Backend detecta device_id diferente al registrado
  ///    ↓
  /// 3. Backend crea DeviceChangeRequest con código de 6 dígitos
  ///    ↓
  /// 4. Backend envía email con código al usuario
  ///    ↓
  /// 5. Backend devuelve requiresDeviceChange: true
  ///    ↓
  /// 6. App muestra pantalla de cambio de dispositivo
  ///    ↓
  /// 7. Usuario ingresa código de 6 dígitos del email
  ///    ↓
  /// 8. App envía código a /auth/device-change/verify
  ///    ↓
  /// 9. Backend valida código y actualiza device_id
  ///    ↓
  /// 10. Backend devuelve token y user
  ///     ↓
  /// 11. Usuario autenticado en nuevo dispositivo
  /// ```
  ///
  /// **Navegación:**
  /// ```dart
  /// if (response.success && response.requiresDeviceChange) {
  ///   Navigator.pushReplacementNamed(
  ///     context,
  ///     '/device-change',
  ///     arguments: {
  ///       'userId': response.userId,
  ///       'requestId': response.requestId,
  ///       'expiresAt': response.expiresAt,
  ///     },
  ///   );
  /// }
  /// ```
  ///
  /// **Campos relacionados presentes cuando este flag es true:**
  /// - [userId]: ID del usuario solicitando cambio
  /// - [requestId]: ID de la solicitud de cambio de dispositivo
  /// - [expiresAt]: Fecha/hora de expiración del código (típicamente 15 minutos)
  ///
  /// **Seguridad:**
  /// - El código tiene tiempo limitado de validez (ver [expiresAt])
  /// - Un solo intento por código (se invalida después de usarse)
  /// - Máximo 3 solicitudes por hora por usuario
  ///
  /// **Default:** `false` (no requiere cambio de dispositivo)
  final bool requiresDeviceChange;

  /// ID del usuario cuando la autenticación está en estado intermedio.
  ///
  /// Este campo se utiliza cuando `success == true` pero aún no se ha emitido
  /// un token porque hay pasos adicionales pendientes (verificación de email
  /// o cambio de dispositivo).
  ///
  /// **Presente cuando:**
  /// - `requiresEmailVerification == true` → Para identificar al usuario que debe verificar
  /// - `requiresDeviceChange == true` → Para identificar al usuario solicitando cambio
  ///
  /// **Ausente cuando:**
  /// - Autenticación completa exitosa (se usa [user.id] en su lugar)
  /// - Error de autenticación (`success == false`)
  ///
  /// **Uso:**
  /// ```dart
  /// // Reenviar email de verificación
  /// Future<void> resendVerificationEmail(int userId) async {
  ///   await dio.post('/auth/resend-verification', data: {'user_id': userId});
  /// }
  ///
  /// // Usar desde respuesta
  /// if (response.requiresEmailVerification && response.userId != null) {
  ///   await resendVerificationEmail(response.userId!);
  /// }
  /// ```
  final int? userId;

  /// ID de la solicitud de cambio de dispositivo.
  ///
  /// Cuando se detecta un nuevo dispositivo, el backend crea un registro en la
  /// tabla `device_change_requests` con un código de verificación. Este campo
  /// contiene el ID de ese registro.
  ///
  /// **Presente únicamente cuando:**
  /// - `success == true`
  /// - `requiresDeviceChange == true`
  ///
  /// **Uso:**
  /// ```dart
  /// // Verificar código de cambio de dispositivo
  /// Future<AuthResponse> verifyDeviceChange({
  ///   required int requestId,
  ///   required String code,
  /// }) async {
  ///   final response = await dio.post('/auth/device-change/verify', data: {
  ///     'request_id': requestId,
  ///     'code': code,
  ///   });
  ///   return AuthResponse.fromJson(response.data);
  /// }
  /// ```
  ///
  /// **Relación con base de datos:**
  /// ```sql
  /// device_change_requests:
  ///   - id (PK)                  ← Este campo
  ///   - user_id (FK)             ← userId
  ///   - code (6 dígitos)
  ///   - expires_at               ← expiresAt
  ///   - verified_at
  ///   - created_at
  /// ```
  final int? requestId;

  /// Fecha y hora de expiración del código de verificación.
  ///
  /// Cuando se requiere cambio de dispositivo, el código de verificación de
  /// 6 dígitos tiene validez limitada por seguridad. Este campo indica cuándo
  /// expirará el código.
  ///
  /// **Tiempo de validez típico:** 15 minutos desde la creación
  ///
  /// **Presente únicamente cuando:**
  /// - `success == true`
  /// - `requiresDeviceChange == true`
  ///
  /// **Uso para mostrar countdown:**
  /// ```dart
  /// if (response.expiresAt != null) {
  ///   final remaining = response.expiresAt!.difference(DateTime.now());
  ///
  ///   if (remaining.isNegative) {
  ///     // Código expirado
  ///     showDialog(
  ///       context: context,
  ///       builder: (_) => AlertDialog(
  ///         title: Text('Código expirado'),
  ///         content: Text('Solicita un nuevo código'),
  ///       ),
  ///     );
  ///   } else {
  ///     // Mostrar tiempo restante
  ///     final minutes = remaining.inMinutes;
  ///     final seconds = remaining.inSeconds % 60;
  ///     print('Tiempo restante: $minutes:${seconds.toString().padLeft(2, '0')}');
  ///   }
  /// }
  /// ```
  ///
  /// **Validación en backend:**
  /// ```php
  /// // Laravel
  /// if ($request->expires_at < now()) {
  ///     return response()->json([
  ///         'success' => false,
  ///         'message' => 'Código expirado. Solicita uno nuevo.'
  ///     ], 400);
  /// }
  /// ```
  ///
  /// **Formato:** ISO 8601 UTC en JSON, parseado a DateTime local
  final DateTime? expiresAt;

  /// Constructor del modelo [AuthResponse].
  ///
  /// Crea una instancia inmutable de la respuesta de autenticación con los
  /// valores proporcionados.
  ///
  /// **Parámetros requeridos:**
  /// - [success]: Indica si la operación fue exitosa (no puede ser null)
  ///
  /// **Parámetros opcionales:**
  /// - [message]: Mensaje descriptivo de la respuesta
  /// - [token]: Token JWT de autenticación (solo si auth completa)
  /// - [user]: Datos del usuario autenticado (solo si auth completa)
  /// - [requiresEmailVerification]: Si requiere verificación de email (default: false)
  /// - [requiresDeviceChange]: Si requiere cambio de dispositivo (default: false)
  /// - [userId]: ID del usuario en estados intermedios
  /// - [requestId]: ID de solicitud de cambio de dispositivo
  /// - [expiresAt]: Fecha de expiración del código de verificación
  ///
  /// **Ejemplo de uso directo (poco común):**
  /// ```dart
  /// final response = AuthResponse(
  ///   success: true,
  ///   token: 'jwt-token-here',
  ///   user: AuthUser(...),
  ///   message: 'Login exitoso',
  /// );
  /// ```
  ///
  /// **Nota:** En la práctica, casi siempre se usa el factory [fromJson] en lugar
  /// del constructor directo, ya que las respuestas vienen del servidor en JSON.
  AuthResponse({
    required this.success,
    this.message,
    this.token,
    this.user,
    this.requiresEmailVerification = false,
    this.requiresDeviceChange = false,
    this.userId,
    this.requestId,
    this.expiresAt,
  });

  /// Factory constructor para crear un [AuthResponse] desde JSON.
  ///
  /// Parsea la respuesta JSON del servidor y crea una instancia del modelo
  /// con todos los campos mapeados correctamente. Este es el método principal
  /// de construcción usado en la aplicación.
  ///
  /// **Mapeo de campos JSON → Dart:**
  /// ```
  /// JSON (snake_case)              →  Dart (camelCase)
  /// ─────────────────────────────────────────────────────────
  /// success                        →  success
  /// message                        →  message
  /// token                          →  token
  /// user {objeto}                  →  user (AuthUser)
  /// requires_email_verification    →  requiresEmailVerification
  /// requires_device_change         →  requiresDeviceChange
  /// user_id                        →  userId
  /// request_id                     →  requestId
  /// expires_at (ISO 8601)          →  expiresAt (DateTime)
  /// ```
  ///
  /// **Manejo de valores null y defaults:**
  /// - `success`: Si ausente o null → `false` (seguro por defecto)
  /// - `requires_email_verification`: Si ausente o null → `false`
  /// - `requires_device_change`: Si ausente o null → `false`
  /// - Resto de campos: Pueden ser null sin problema
  ///
  /// **Parseo especial:**
  ///
  /// 1. **Campo `user`:**
  ///    ```dart
  ///    json['user'] != null ? AuthUser.fromJson(json['user']) : null
  ///    ```
  ///    Delega el parseo del objeto anidado al modelo [AuthUser]
  ///
  /// 2. **Campo `expiresAt`:**
  ///    ```dart
  ///    json['expires_at'] != null ? DateTime.parse(json['expires_at']) : null
  ///    ```
  ///    Convierte string ISO 8601 a objeto DateTime
  ///
  /// **Ejemplo JSON de entrada (login exitoso):**
  /// ```json
  /// {
  ///   "success": true,
  ///   "message": "Login exitoso",
  ///   "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  ///   "user": {
  ///     "id": 123,
  ///     "email": "user@example.com",
  ///     "name": "Juan Pérez",
  ///     "email_verified_at": "2024-01-15T10:30:00.000000Z",
  ///     "device_id": "device-uuid-12345",
  ///     "created_at": "2024-01-10T08:00:00.000000Z",
  ///     "updated_at": "2024-01-15T10:30:00.000000Z"
  ///   },
  ///   "requires_email_verification": false,
  ///   "requires_device_change": false
  /// }
  /// ```
  ///
  /// **Ejemplo de uso típico en servicio:**
  /// ```dart
  /// Future<AuthResponse> login(String email, String password) async {
  ///   try {
  ///     final response = await dio.post(
  ///       '/auth/login',
  ///       data: {'email': email, 'password': password},
  ///     );
  ///
  ///     // Parsear respuesta JSON a modelo
  ///     return AuthResponse.fromJson(response.data);
  ///   } on DioException catch (e) {
  ///     if (e.response?.data != null) {
  ///       // Incluso errores vienen en formato AuthResponse
  ///       return AuthResponse.fromJson(e.response!.data);
  ///     }
  ///     rethrow;
  ///   }
  /// }
  /// ```
  ///
  /// **Manejo de diferentes escenarios:**
  /// ```dart
  /// // Escenario 1: Login completo
  /// final json1 = {'success': true, 'token': '...', 'user': {...}};
  /// final resp1 = AuthResponse.fromJson(json1);
  /// print(resp1.token);  // 'jwt-token'
  ///
  /// // Escenario 2: Requiere verificación
  /// final json2 = {'success': true, 'requires_email_verification': true, 'user_id': 123};
  /// final resp2 = AuthResponse.fromJson(json2);
  /// print(resp2.requiresEmailVerification);  // true
  /// print(resp2.userId);  // 123
  ///
  /// // Escenario 3: Requiere cambio dispositivo
  /// final json3 = {
  ///   'success': true,
  ///   'requires_device_change': true,
  ///   'user_id': 123,
  ///   'request_id': 456,
  ///   'expires_at': '2024-01-18T15:30:00Z'
  /// };
  /// final resp3 = AuthResponse.fromJson(json3);
  /// print(resp3.requiresDeviceChange);  // true
  /// print(resp3.expiresAt);  // DateTime(2024, 1, 18, 15, 30)
  ///
  /// // Escenario 4: Error
  /// final json4 = {'success': false, 'message': 'Credenciales incorrectas'};
  /// final resp4 = AuthResponse.fromJson(json4);
  /// print(resp4.success);  // false
  /// print(resp4.message);  // 'Credenciales incorrectas'
  /// ```
  ///
  /// **Consideraciones de null-safety:**
  /// - El operador `??` proporciona defaults seguros para campos críticos
  /// - Los campos opcionales se marcan explícitamente como `Type?`
  /// - No se lanzan excepciones si faltan campos opcionales
  ///
  /// **Ver también:**
  /// - [AuthUser.fromJson] - Factory del modelo de usuario
  /// - [AuthService.login] - Donde se usa este factory
  /// - [AuthService.register] - Otro lugar de uso
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] ?? false,
      message: json['message'],
      token: json['token'],
      user: json['user'] != null ? AuthUser.fromJson(json['user']) : null,
      requiresEmailVerification: json['requires_email_verification'] ?? false,
      requiresDeviceChange: json['requires_device_change'] ?? false,
      userId: json['user_id'],
      requestId: json['request_id'],
      expiresAt: json['expires_at'] != null ? DateTime.parse(json['expires_at']) : null,
    );
  }
}
