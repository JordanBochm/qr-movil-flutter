// ============================================================================
// CETAM - Centro Tecnológico de Análisis y Modelado
// ============================================================================
// Proyecto:        Order QR Mobile App
// Archivo:         device_change_request.dart
// Descripción:     Modelo de solicitud de cambio de dispositivo
// Autor:           CETAM Development Team
// Fecha creación:  2024-01-15
// Última modificación: 2024-01-18
// Versión:         1.2.0
// ============================================================================
// Changelog:
// - 2024-01-15: Creación inicial del modelo DeviceChangeRequest
// - 2024-01-17: Añadidos getters de conveniencia (isExpired, isPending, etc.)
// - 2024-01-18: Agregado getter timeUntilExpiry para countdown UI
// ============================================================================

/// Modelo de datos que representa una solicitud de cambio de dispositivo.
///
/// Cuando un usuario intenta iniciar sesión desde un dispositivo diferente
/// al registrado, el sistema de seguridad crea una solicitud de cambio de
/// dispositivo que debe ser verificada mediante un código enviado por email.
///
/// **Flujo completo de cambio de dispositivo:**
/// ```
/// 1. Usuario intenta login desde nuevo dispositivo (Device B)
///    ↓
/// 2. Backend detecta device_id diferente al registrado (Device A)
///    ↓
/// 3. Backend crea DeviceChangeRequest:
///    - Genera código de 6 dígitos
///    - Establece expiración (15 minutos)
///    - Status = "pending"
///    ↓
/// 4. Backend envía email con código al usuario
///    ↓
/// 5. App muestra pantalla de verificación con countdown
///    ↓
/// 6. Usuario ingresa código de 6 dígitos
///    ↓
/// 7. App envía POST /auth/device-change/verify con:
///    - request_id
///    - code (6 dígitos)
///    ↓
/// 8. Backend valida:
///    - Código correcto?
///    - No expirado?
///    - Status = "pending"?
///    ↓
/// 9. Backend actualiza:
///    - user.current_device_id = new_device_id
///    - request.status = "verified"
///    - request.verified_at = now()
///    ↓
/// 10. Backend devuelve AuthResponse con token
///     ↓
/// 11. Usuario autenticado en Device B
///     Device A queda desautorizado
/// ```
///
/// **Estados posibles:**
///
/// 1. **"pending"** (Pendiente de verificación):
///    - Solicitud creada, código enviado
///    - Esperando que usuario ingrese código
///    - Aún no expirado
///
/// 2. **"verified"** (Verificado exitosamente):
///    - Usuario ingresó código correcto
///    - Dispositivo cambiado exitosamente
///    - Solicitud completada
///
/// 3. **"expired"** (Expirado):
///    - Pasaron más de 15 minutos
///    - Código ya no válido
///    - Usuario debe solicitar nuevo código
///
/// 4. **"rejected"** (Rechazado):
///    - Usuario canceló el proceso
///    - Intentos de código excedidos (3 max)
///
/// **Seguridad:**
///
/// - **Tiempo limitado:** Código expira en 15 minutos
/// - **Un solo uso:** Código se invalida después de usarse
/// - **Intentos limitados:** Máximo 3 intentos por solicitud
/// - **Rate limiting:** Máximo 3 solicitudes por hora por usuario
/// - **Notificación:** Email enviado a usuario sobre intento de cambio
///
/// **Uso en UI:**
/// ```dart
/// // En pantalla de device change
/// class DeviceChangeScreen extends StatefulWidget {
///   final DeviceChangeRequest request;
///
///   @override
///   Widget build(BuildContext context) {
///     if (request.isExpired) {
///       return ExpiredCodeWidget(
///         onResend: () => _resendCode(),
///       );
///     }
///
///     if (request.isVerified) {
///       return SuccessWidget(
///         message: 'Dispositivo cambiado exitosamente',
///       );
///     }
///
///     return CodeInputWidget(
///       timeRemaining: request.timeUntilExpiry,
///       onSubmit: (code) => _verifyCode(code),
///     );
///   }
/// }
/// ```
///
/// **Countdown timer:**
/// ```dart
/// // Mostrar tiempo restante
/// Timer.periodic(Duration(seconds: 1), (timer) {
///   if (request.isExpired) {
///     timer.cancel();
///     showExpiredDialog();
///   } else {
///     setState(() {
///       final remaining = request.timeUntilExpiry;
///       final minutes = remaining.inMinutes;
///       final seconds = remaining.inSeconds % 60;
///       _timeText = '$minutes:${seconds.toString().padLeft(2, '0')}';
///     });
///   }
/// });
/// ```
///
/// **Relación con otros modelos:**
/// - Se incluye en [AuthResponse] cuando `requiresDeviceChange == true`
/// - Contiene información para mostrar en pantalla de cambio de dispositivo
/// - Se usa en [AuthService.verifyDeviceChange] para completar proceso
///
/// **Formato JSON esperado del servidor:**
/// ```json
/// {
///   "request_id": 123,
///   "old_device_id": "device-uuid-aaaaa",
///   "new_device_id": "device-uuid-bbbbb",
///   "expires_at": "2024-01-18T15:45:00Z",
///   "status": "pending",
///   "code": "123456",
///   "attempts": 0,
///   "created_at": "2024-01-18T15:30:00Z"
/// }
/// ```
/// **Nota:** El campo `code` NO se incluye en las respuestas al cliente por seguridad.
/// El código solo se envía por email.
///
/// **Ver también:**
/// - [AuthResponse] - Contiene este modelo cuando requiere cambio de dispositivo
/// - [AuthService.verifyDeviceChange] - Método para verificar el código
/// - [AuthUser] - Modelo de usuario con currentDeviceId
class DeviceChangeRequest {
  /// ID único de la solicitud de cambio de dispositivo.
  ///
  /// Identificador primario de la solicitud en la base de datos del backend.
  /// Se usa para referenciar la solicitud al verificar el código.
  ///
  /// **Uso:**
  /// ```dart
  /// // Enviar al backend para verificar código
  /// await authService.verifyDeviceChange(
  ///   requestId: request.requestId,
  ///   code: '123456',
  /// );
  /// ```
  ///
  /// **Tabla en base de datos:**
  /// ```sql
  /// device_change_requests:
  ///   - id (PK)           ← Este campo
  ///   - user_id (FK)
  ///   - code (encriptado)
  ///   - old_device_id
  ///   - new_device_id
  ///   - expires_at
  ///   - status
  ///   - attempts
  ///   - verified_at
  ///   - created_at
  /// ```
  final int requestId;

  /// ID del dispositivo anterior del usuario (si existe).
  ///
  /// **Opcionalidad:** Campo OPCIONAL, puede ser `null`.
  ///
  /// **Presente cuando:**
  /// - Usuario tiene un dispositivo previamente vinculado
  /// - Es un cambio de dispositivo (Device A → Device B)
  ///
  /// **Ausente (null) cuando:**
  /// - Usuario nunca vinculó un dispositivo antes
  /// - Es la primera vinculación de dispositivo
  /// - Usuario registrado en web y ahora accede desde móvil
  ///
  /// **Uso:**
  /// ```dart
  /// if (request.oldDeviceId != null) {
  ///   print('Cambiando de dispositivo:');
  ///   print('  Anterior: ${request.oldDeviceId}');
  ///   print('  Nuevo: ${request.newDeviceId}');
  /// } else {
  ///   print('Primera vinculación de dispositivo: ${request.newDeviceId}');
  /// }
  /// ```
  ///
  /// **Mostrar en UI:**
  /// ```dart
  /// Text(
  ///   request.oldDeviceId != null
  ///     ? 'Se detectó un intento de acceso desde un nuevo dispositivo'
  ///     : 'Se detectó un intento de vincular este dispositivo',
  /// )
  /// ```
  ///
  /// **Seguridad:**
  /// Este campo permite al usuario identificar si realmente inició el cambio:
  /// - Si reconoce el dispositivo anterior → legítimo
  /// - Si NO reconoce el dispositivo → posible ataque
  final String? oldDeviceId;

  /// ID del nuevo dispositivo que se está intentando vincular.
  ///
  /// **Requerido:** Este campo SIEMPRE debe estar presente.
  ///
  /// Contiene el UUID del dispositivo desde el cual el usuario está intentando
  /// iniciar sesión y que será vinculado tras verificación exitosa.
  ///
  /// **Formato:**
  /// UUID v4 o identificador único del dispositivo
  /// Ejemplo: `"550e8400-e29b-41d4-a716-446655440000"`
  ///
  /// **Flujo:**
  /// ```dart
  /// 1. App obtiene device ID del dispositivo actual
  ///    final deviceId = await getDeviceId();
  ///    ↓
  /// 2. Usuario intenta login con este device ID
  ///    await authService.login(email, password, deviceId: deviceId);
  ///    ↓
  /// 3. Backend detecta deviceId != user.currentDeviceId
  ///    ↓
  /// 4. Backend crea solicitud con newDeviceId = deviceId
  ///    ↓
  /// 5. Tras verificación, backend actualiza:
  ///    user.currentDeviceId = request.newDeviceId
  /// ```
  ///
  /// **Uso:**
  /// ```dart
  /// print('Nuevo dispositivo: ${request.newDeviceId}');
  ///
  /// // Verificar si coincide con dispositivo actual (validación local)
  /// final currentDeviceId = await getDeviceId();
  /// if (request.newDeviceId == currentDeviceId) {
  ///   print('✓ Solicitud es para este dispositivo');
  /// } else {
  ///   print('⚠ Advertencia: IDs no coinciden');
  /// }
  /// ```
  final String newDeviceId;

  /// Fecha y hora de expiración del código de verificación.
  ///
  /// **Requerido:** Este campo SIEMPRE debe estar presente.
  ///
  /// Define el momento exacto en que el código de verificación deja de ser
  /// válido. Por seguridad, los códigos tienen validez limitada.
  ///
  /// **Tiempo de validez típico:** 15 minutos desde creación
  ///
  /// **Cálculo en backend:**
  /// ```php
  /// // Laravel
  /// $expiresAt = now()->addMinutes(15);
  /// ```
  ///
  /// **Formato en JSON:**
  /// ISO 8601 UTC: `"2024-01-18T15:45:00.000000Z"`
  ///
  /// **Uso para verificar expiración:**
  /// ```dart
  /// if (request.isExpired) {
  ///   showDialog(
  ///     context: context,
  ///     builder: (_) => AlertDialog(
  ///       title: Text('Código expirado'),
  ///       content: Text('El código ha expirado. Solicita uno nuevo.'),
  ///       actions: [
  ///         TextButton(
  ///           onPressed: () => _resendCode(),
  ///           child: Text('Solicitar nuevo código'),
  ///         ),
  ///       ],
  ///     ),
  ///   );
  /// }
  /// ```
  ///
  /// **Mostrar countdown:**
  /// ```dart
  /// // Actualizar cada segundo
  /// Timer.periodic(Duration(seconds: 1), (timer) {
  ///   if (!request.isExpired) {
  ///     final remaining = request.timeUntilExpiry;
  ///     final minutes = remaining.inMinutes;
  ///     final seconds = remaining.inSeconds % 60;
  ///     setState(() {
  ///       _countdown = '$minutes:${seconds.toString().padLeft(2, '0')}';
  ///     });
  ///   } else {
  ///     timer.cancel();
  ///   }
  /// });
  /// ```
  ///
  /// **Ver también:**
  /// - [isExpired] - Getter para verificar si ya expiró
  /// - [timeUntilExpiry] - Getter para obtener tiempo restante
  final DateTime expiresAt;

  /// Estado actual de la solicitud de cambio de dispositivo.
  ///
  /// **Requerido:** Este campo SIEMPRE debe estar presente.
  ///
  /// Indica en qué fase del proceso de cambio de dispositivo se encuentra
  /// la solicitud.
  ///
  /// **Valores posibles:**
  ///
  /// 1. **"pending"** (Pendiente):
  ///    - Estado inicial después de crear solicitud
  ///    - Código enviado por email
  ///    - Esperando que usuario ingrese código
  ///
  /// 2. **"verified"** (Verificado):
  ///    - Usuario ingresó código correcto
  ///    - Dispositivo cambiado exitosamente
  ///    - Proceso completado
  ///
  /// 3. **"expired"** (Expirado):
  ///    - Tiempo de validez transcurrido
  ///    - Código ya no válido
  ///    - Requiere nueva solicitud
  ///
  /// 4. **"rejected"** (Rechazado):
  ///    - Usuario canceló el proceso
  ///    - Excedió intentos máximos (3)
  ///    - Administrador rechazó manualmente
  ///
  /// **Default en JSON:** `"pending"` si el campo está ausente
  ///
  /// **Uso en lógica de negocio:**
  /// ```dart
  /// switch (request.status) {
  ///   case 'pending':
  ///     return CodeInputScreen(request: request);
  ///
  ///   case 'verified':
  ///     // Cambio exitoso, continuar al home
  ///     Navigator.pushReplacementNamed(context, '/home');
  ///     break;
  ///
  ///   case 'expired':
  ///     return ExpiredCodeScreen(
  ///       onResend: () => _createNewRequest(),
  ///     );
  ///
  ///   case 'rejected':
  ///     return RejectedRequestScreen(
  ///       message: 'Solicitud rechazada. Contacta soporte.',
  ///     );
  /// }
  /// ```
  ///
  /// **Transiciones de estado:**
  /// ```
  /// pending → verified   (código correcto)
  /// pending → expired    (timeout)
  /// pending → rejected   (intentos excedidos o cancelación)
  /// ```
  ///
  /// **Validación en backend:**
  /// ```php
  /// // Laravel
  /// if ($request->status !== 'pending') {
  ///     return response()->json([
  ///         'success' => false,
  ///         'message' => 'Solicitud ya procesada o expirada'
  ///     ], 400);
  /// }
  /// ```
  ///
  /// **Ver también:**
  /// - [isPending] - Getter para verificar si está pendiente
  /// - [isVerified] - Getter para verificar si está verificado
  final String status;

  /// Constructor del modelo [DeviceChangeRequest].
  ///
  /// Crea una instancia inmutable de la solicitud de cambio de dispositivo
  /// con los valores proporcionados.
  ///
  /// **Parámetros requeridos:**
  /// - [requestId]: ID único de la solicitud
  /// - [newDeviceId]: UUID del nuevo dispositivo
  /// - [expiresAt]: Fecha/hora de expiración del código
  /// - [status]: Estado actual de la solicitud
  ///
  /// **Parámetros opcionales:**
  /// - [oldDeviceId]: UUID del dispositivo anterior (null si es primera vinculación)
  ///
  /// **Ejemplo de uso directo (poco común):**
  /// ```dart
  /// final request = DeviceChangeRequest(
  ///   requestId: 123,
  ///   oldDeviceId: 'device-uuid-aaaaa',
  ///   newDeviceId: 'device-uuid-bbbbb',
  ///   expiresAt: DateTime.now().add(Duration(minutes: 15)),
  ///   status: 'pending',
  /// );
  /// ```
  ///
  /// **Nota:** En la práctica, casi siempre se usa el factory [fromJson] en lugar
  /// del constructor directo, ya que las solicitudes vienen del servidor en JSON.
  DeviceChangeRequest({
    required this.requestId,
    this.oldDeviceId,
    required this.newDeviceId,
    required this.expiresAt,
    required this.status,
  });

  /// Factory constructor para crear un [DeviceChangeRequest] desde JSON.
  ///
  /// Parsea la respuesta JSON del servidor y crea una instancia del modelo
  /// con todos los campos mapeados correctamente.
  ///
  /// **Mapeo de campos JSON → Dart:**
  /// ```
  /// JSON (snake_case)       →  Dart (camelCase)
  /// ────────────────────────────────────────────
  /// request_id | id         →  requestId
  /// old_device_id           →  oldDeviceId
  /// new_device_id           →  newDeviceId
  /// expires_at (ISO 8601)   →  expiresAt (DateTime)
  /// status                  →  status
  /// ```
  ///
  /// **Manejo de campos alternativos:**
  /// - `requestId`: Intenta `request_id` primero, luego `id` como fallback
  /// - `status`: Usa valor del JSON, o `"pending"` si ausente (default seguro)
  ///
  /// **Parseo especial de fecha:**
  /// ```dart
  /// DateTime.parse(json['expires_at'])  // ISO 8601 → DateTime
  /// ```
  ///
  /// **Ejemplo JSON de entrada:**
  /// ```json
  /// {
  ///   "request_id": 123,
  ///   "old_device_id": "device-uuid-aaaaa",
  ///   "new_device_id": "device-uuid-bbbbb",
  ///   "expires_at": "2024-01-18T15:45:00.000000Z",
  ///   "status": "pending",
  ///   "created_at": "2024-01-18T15:30:00Z",
  ///   "attempts": 0
  /// }
  /// ```
  ///
  /// **Uso típico:**
  /// ```dart
  /// // En AuthResponse.fromJson cuando requiresDeviceChange == true
  /// factory AuthResponse.fromJson(Map<String, dynamic> json) {
  ///   return AuthResponse(
  ///     requiresDeviceChange: json['requires_device_change'] ?? false,
  ///     deviceChangeRequest: json['device_change_request'] != null
  ///         ? DeviceChangeRequest.fromJson(json['device_change_request'])
  ///         : null,
  ///     // ... otros campos
  ///   );
  /// }
  ///
  /// // Respuesta de verificación de código
  /// Future<DeviceChangeRequest> checkStatus(int requestId) async {
  ///   final response = await dio.get('/auth/device-change/$requestId');
  ///   return DeviceChangeRequest.fromJson(response.data);
  /// }
  /// ```
  ///
  /// **Navegación condicional basada en la solicitud:**
  /// ```dart
  /// final response = AuthResponse.fromJson(jsonData);
  /// if (response.requiresDeviceChange && response.deviceChangeRequest != null) {
  ///   final request = response.deviceChangeRequest!;
  ///
  ///   if (request.isExpired) {
  ///     Navigator.pushNamed(context, '/device-change-expired');
  ///   } else if (request.isPending) {
  ///     Navigator.pushNamed(
  ///       context,
  ///       '/device-change-verify',
  ///       arguments: request,
  ///     );
  ///   }
  /// }
  /// ```
  factory DeviceChangeRequest.fromJson(Map<String, dynamic> json) {
    return DeviceChangeRequest(
      requestId: json['request_id'] ?? json['id'],
      oldDeviceId: json['old_device_id'],
      newDeviceId: json['new_device_id'],
      expiresAt: DateTime.parse(json['expires_at']),
      status: json['status'] ?? 'pending',
    );
  }

  /// Convierte el modelo [DeviceChangeRequest] a un mapa JSON.
  ///
  /// Serializa la solicitud a formato JSON para:
  /// - Persistirla localmente si es necesario
  /// - Enviarla en peticiones API (poco común)
  /// - Logging/debugging
  ///
  /// **Mapeo Dart → JSON:**
  /// ```
  /// Dart (camelCase)      →  JSON (snake_case)
  /// ──────────────────────────────────────────
  /// requestId             →  request_id
  /// oldDeviceId           →  old_device_id
  /// newDeviceId           →  new_device_id
  /// expiresAt             →  expires_at (ISO 8601)
  /// status                →  status
  /// ```
  ///
  /// **Manejo de fecha:**
  /// ```dart
  /// expiresAt.toIso8601String()  // DateTime → "2024-01-18T15:45:00.000Z"
  /// ```
  ///
  /// **Ejemplo de salida JSON:**
  /// ```json
  /// {
  ///   "request_id": 123,
  ///   "old_device_id": "device-uuid-aaaaa",
  ///   "new_device_id": "device-uuid-bbbbb",
  ///   "expires_at": "2024-01-18T15:45:00.000Z",
  ///   "status": "pending"
  /// }
  /// ```
  ///
  /// **Uso típico:**
  /// ```dart
  /// // Persistir solicitud localmente para reanudar proceso
  /// Future<void> saveRequest(DeviceChangeRequest request) async {
  ///   final prefs = await SharedPreferences.getInstance();
  ///   final requestJson = jsonEncode(request.toJson());
  ///   await prefs.setString('pending_device_change', requestJson);
  /// }
  ///
  /// // Restaurar solicitud guardada
  /// Future<DeviceChangeRequest?> loadSavedRequest() async {
  ///   final prefs = await SharedPreferences.getInstance();
  ///   final requestJson = prefs.getString('pending_device_change');
  ///   if (requestJson != null) {
  ///     final data = jsonDecode(requestJson);
  ///     return DeviceChangeRequest.fromJson(data);
  ///   }
  ///   return null;
  /// }
  /// ```
  Map<String, dynamic> toJson() {
    return {
      'request_id': requestId,
      'old_device_id': oldDeviceId,
      'new_device_id': newDeviceId,
      'expires_at': expiresAt.toIso8601String(),
      'status': status,
    };
  }

  /// Indica si el código de verificación ha expirado.
  ///
  /// Compara [expiresAt] con la fecha/hora actual para determinar si el
  /// código de verificación aún es válido.
  ///
  /// **Retorna:**
  /// - `true`: El código ha expirado (expiresAt está en el pasado)
  /// - `false`: El código aún es válido (expiresAt está en el futuro)
  ///
  /// **Implementación:**
  /// ```dart
  /// expiresAt.isBefore(DateTime.now())
  /// ```
  ///
  /// **Uso en UI:**
  /// ```dart
  /// // Verificar antes de permitir ingreso de código
  /// @override
  /// Widget build(BuildContext context) {
  ///   if (request.isExpired) {
  ///     return ExpiredCodeView(
  ///       message: 'El código ha expirado',
  ///       onResend: () async {
  ///         // Solicitar nuevo código
  ///         await authService.resendDeviceChangeCode(request.requestId);
  ///       },
  ///     );
  ///   }
  ///
  ///   return CodeInputView(
  ///     onSubmit: (code) => _verifyCode(code),
  ///   );
  /// }
  /// ```
  ///
  /// **Uso en Timer:**
  /// ```dart
  /// Timer.periodic(Duration(seconds: 1), (timer) {
  ///   if (request.isExpired) {
  ///     timer.cancel();
  ///     setState(() {
  ///       _showExpiredMessage = true;
  ///     });
  ///   }
  /// });
  /// ```
  ///
  /// **Validación antes de enviar código:**
  /// ```dart
  /// Future<void> verifyCode(String code) async {
  ///   if (request.isExpired) {
  ///     showSnackBar('El código ha expirado. Solicita uno nuevo.');
  ///     return;
  ///   }
  ///
  ///   // Proceder con verificación
  ///   await authService.verifyDeviceChange(request.requestId, code);
  /// }
  /// ```
  bool get isExpired => expiresAt.isBefore(DateTime.now());

  /// Indica si la solicitud está en estado pendiente.
  ///
  /// Verifica si el campo [status] es igual a `"pending"`, lo que significa
  /// que la solicitud aún espera verificación del usuario.
  ///
  /// **Retorna:**
  /// - `true`: Estado es "pending" (esperando código)
  /// - `false`: Estado es otro ("verified", "expired", "rejected")
  ///
  /// **Uso en lógica de navegación:**
  /// ```dart
  /// if (request.isPending && !request.isExpired) {
  ///   // Mostrar pantalla de ingreso de código
  ///   Navigator.pushNamed(
  ///     context,
  ///     '/device-change-verify',
  ///     arguments: request,
  ///   );
  /// } else if (request.isVerified) {
  ///   // Cambio exitoso, ir al home
  ///   Navigator.pushReplacementNamed(context, '/home');
  /// }
  /// ```
  ///
  /// **Uso en UI condicional:**
  /// ```dart
  /// // Mostrar botón apropiado según estado
  /// ElevatedButton(
  ///   onPressed: request.isPending ? () => _submitCode() : null,
  ///   child: Text(
  ///     request.isPending
  ///         ? 'Verificar código'
  ///         : 'Código ya procesado',
  ///   ),
  /// )
  /// ```
  bool get isPending => status == 'pending';

  /// Indica si la solicitud fue verificada exitosamente.
  ///
  /// Verifica si el campo [status] es igual a `"verified"`, lo que significa
  /// que el usuario ingresó el código correcto y el dispositivo fue cambiado.
  ///
  /// **Retorna:**
  /// - `true`: Estado es "verified" (cambio exitoso)
  /// - `false`: Estado es otro ("pending", "expired", "rejected")
  ///
  /// **Uso después de verificar código:**
  /// ```dart
  /// Future<void> verifyCode(String code) async {
  ///   final response = await authService.verifyDeviceChange(
  ///     requestId: request.requestId,
  ///     code: code,
  ///   );
  ///
  ///   if (response.success) {
  ///     final updatedRequest = DeviceChangeRequest.fromJson(
  ///       response.data['device_change_request'],
  ///     );
  ///
  ///     if (updatedRequest.isVerified) {
  ///       // Éxito - navegar al home
  ///       Navigator.pushReplacementNamed(context, '/home');
  ///     }
  ///   }
  /// }
  /// ```
  ///
  /// **Uso en UI de resultado:**
  /// ```dart
  /// if (request.isVerified) {
  ///   return SuccessView(
  ///     icon: Icons.check_circle,
  ///     title: '¡Dispositivo vinculado!',
  ///     message: 'Tu nuevo dispositivo ha sido vinculado exitosamente',
  ///     onContinue: () => Navigator.pushReplacementNamed(context, '/home'),
  ///   );
  /// }
  /// ```
  bool get isVerified => status == 'verified';

  /// Obtiene el tiempo restante hasta la expiración del código.
  ///
  /// Calcula la diferencia entre [expiresAt] y la fecha/hora actual,
  /// retornando un [Duration] que representa el tiempo que falta para
  /// que el código expire.
  ///
  /// **Retorna:**
  /// - [Duration] positivo: Si aún no ha expirado (tiempo restante)
  /// - [Duration] negativo: Si ya expiró (tiempo transcurrido desde expiración)
  ///
  /// **Implementación:**
  /// ```dart
  /// expiresAt.difference(DateTime.now())
  /// ```
  ///
  /// **Uso para mostrar countdown:**
  /// ```dart
  /// // En un StatefulWidget con Timer
  /// String _formatTimeRemaining() {
  ///   final remaining = request.timeUntilExpiry;
  ///
  ///   if (remaining.isNegative) {
  ///     return '0:00';
  ///   }
  ///
  ///   final minutes = remaining.inMinutes;
  ///   final seconds = remaining.inSeconds % 60;
  ///   return '$minutes:${seconds.toString().padLeft(2, '0')}';
  /// }
  ///
  /// // Actualizar cada segundo
  /// @override
  /// void initState() {
  ///   super.initState();
  ///   _timer = Timer.periodic(Duration(seconds: 1), (_) {
  ///     setState(() {
  ///       _timeText = _formatTimeRemaining();
  ///     });
  ///   });
  /// }
  ///
  /// // UI
  /// Text(
  ///   'Código expira en: $_timeText',
  ///   style: TextStyle(
  ///     color: request.timeUntilExpiry.inMinutes < 2
  ///         ? Colors.red  // Advertencia en últimos 2 minutos
  ///         : Colors.grey,
  ///   ),
  /// )
  /// ```
  ///
  /// **Uso para mostrar barra de progreso:**
  /// ```dart
  /// // Asumiendo tiempo total de 15 minutos
  /// final totalSeconds = 15 * 60;  // 900 segundos
  /// final remainingSeconds = request.timeUntilExpiry.inSeconds;
  /// final progress = remainingSeconds / totalSeconds;
  ///
  /// LinearProgressIndicator(
  ///   value: progress.clamp(0.0, 1.0),
  ///   backgroundColor: Colors.grey[300],
  ///   valueColor: AlwaysStoppedAnimation<Color>(
  ///     progress > 0.5 ? Colors.green :
  ///     progress > 0.2 ? Colors.orange :
  ///     Colors.red,
  ///   ),
  /// )
  /// ```
  ///
  /// **Uso para cambiar color según urgencia:**
  /// ```dart
  /// Color _getUrgencyColor() {
  ///   final remaining = request.timeUntilExpiry;
  ///
  ///   if (remaining.inMinutes >= 10) return Colors.green;   // > 10 min
  ///   if (remaining.inMinutes >= 5) return Colors.orange;   // 5-10 min
  ///   if (remaining.inMinutes >= 2) return Colors.red[300]!; // 2-5 min
  ///   return Colors.red[700]!;  // < 2 min (urgente)
  /// }
  /// ```
  ///
  /// **Importante:**
  /// - Verificar si es negativo antes de usar en UI
  /// - Usar con [Timer.periodic] para actualizaciones en tiempo real
  /// - Cancelar timers en `dispose()` para evitar memory leaks
  Duration get timeUntilExpiry => expiresAt.difference(DateTime.now());
}
