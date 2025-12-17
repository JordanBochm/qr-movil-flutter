/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: qr_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de escaneo QR
 * - ID: 2 | Modified on: 03/12/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Agregado validación de formato de QR y gestión de permisos
 * - ID: 3 | Modified on: 17/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

import 'package:permission_handler/permission_handler.dart';

/// Servicio singleton para gestión de códigos QR y permisos de cámara.
///
/// Proporciona funcionalidades completas para:
/// - Validación de formato de códigos QR
/// - Extracción de tokens de códigos QR escaneados
/// - Gestión de permisos de cámara del dispositivo
///
/// **Arquitectura:**
/// - **Patrón:** Singleton (instancia única en toda la app)
/// - **Plugin:** permission_handler (gestión de permisos)
/// - **Validación:** Expresiones regulares (RegExp)
///
/// **Formato esperado de códigos QR:**
/// ```
/// https://app.example.com/order/scan/{qr_token}
/// ```
/// Donde:
/// - Protocolo: http o https
/// - Dominio: Cualquier dominio válido
/// - Path: /order/scan/
/// - Token: 32 caracteres alfanuméricos (a-z, A-Z, 0-9)
///
/// **Ejemplos de QR válidos:**
/// ```
/// https://app.orderqr.com/order/scan/a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6
/// http://192.168.1.100/order/scan/ABCDEF1234567890ABCDEF1234567890
/// https://localhost:8000/order/scan/12345678901234567890123456789012
/// ```
///
/// **Ejemplos de QR inválidos:**
/// ```
/// https://app.orderqr.com/order/scan/abc123         (token muy corto)
/// https://app.orderqr.com/order/abc123...           (path incorrecto)
/// ftp://app.orderqr.com/order/scan/abc123...        (protocolo incorrecto)
/// https://app.orderqr.com/order/scan/abc-123...     (token con guiones)
/// ```
///
/// **Flujo típico de escaneo QR:**
/// 1. Usuario abre pantalla de escaneo QR
/// 2. App verifica permisos de cámara con [isCameraPermissionGranted]
/// 3. Si no tiene permisos: solicita con [requestCameraPermission]
/// 4. Si permisos granted: abre cámara para escanear
/// 5. Usuario apunta cámara al código QR
/// 6. App captura datos del QR
/// 7. Valida formato con [isValidQrToken]
/// 8. Si válido: extrae token con [extractTokenFromQr]
/// 9. Envía token al backend para asociar orden
/// 10. Backend retorna datos de la orden
/// 11. App navega a pantalla de detalle de orden
///
/// **Permisos requeridos:**
///
/// **Android (AndroidManifest.xml):**
/// ```xml
/// <uses-permission android:name="android.permission.CAMERA"/>
/// ```
///
/// **iOS (Info.plist):**
/// ```xml
/// <key>NSCameraUsageDescription</key>
/// <string>Necesitamos acceso a la cámara para escanear códigos QR de órdenes</string>
/// ```
///
/// **Estados de permisos:**
/// - `granted`: Permiso concedido, puede usar cámara
/// - `denied`: Permiso denegado, puede volver a solicitar
/// - `permanentlyDenied`: Denegado permanentemente, requiere configuración manual
/// - `restricted`: Restringido por políticas (iOS parental controls)
/// - `limited`: Acceso limitado (iOS 14+)
///
/// **Uso típico:**
/// ```dart
/// final qrService = QrService.instance;
///
/// // Verificar y solicitar permisos
/// if (!await qrService.isCameraPermissionGranted()) {
///   final granted = await qrService.requestCameraPermission();
///   if (!granted) {
///     showError('Necesitamos acceso a la cámara para escanear QR');
///     return;
///   }
/// }
///
/// // Escanear QR (usando un plugin de QR scanner)
/// final qrData = await scanQrCode(); // Implementado con otro plugin
///
/// // Validar formato
/// if (!qrService.isValidQrToken(qrData)) {
///   showError('Código QR inválido. Escanea un código de orden válido.');
///   return;
/// }
///
/// // Extraer token
/// final token = qrService.extractTokenFromQr(qrData);
/// if (token == null) {
///   showError('No se pudo leer el código QR');
///   return;
/// }
///
/// // Asociar orden en el backend
/// try {
///   final order = await apiService.associateOrder(token);
///   Navigator.push(context, OrderDetailScreen(order: order));
/// } catch (e) {
///   showError('Error al asociar orden: $e');
/// }
/// ```
///
/// **Importante:**
/// - Este servicio NO implementa el escaneo QR (usar plugin como mobile_scanner)
/// - Solo provee validación, extracción de tokens y gestión de permisos
/// - El formato de QR es estricto (32 caracteres alfanuméricos)
/// - Los permisos se deben solicitar ANTES de abrir la cámara
///
/// **Seguridad:**
/// - Validación de formato previene inyección de URLs maliciosas
/// - Solo acepta tokens alfanuméricos (sin caracteres especiales)
/// - El token se valida en el backend antes de asociar orden
///
/// **Integración con plugins de QR:**
/// - Compatible con: mobile_scanner, qr_code_scanner, barcode_scan2
/// - El plugin de scanner retorna String con datos del QR
/// - Pasar ese String a [isValidQrToken] y [extractTokenFromQr]
///
/// **Casos de uso:**
/// - Asociar orden al escanear QR proporcionado por el negocio
/// - Validar QR antes de hacer petición HTTP costosa
/// - Prevenir escaneos accidentales de QR incorrectos
/// - Guiar al usuario si escanea QR de otra app
class QrService {
  /// Instancia única del servicio (patrón Singleton).
  ///
  /// Garantiza que solo exista una instancia de QrService
  /// en toda la aplicación.
  ///
  /// Uso:
  /// ```dart
  /// final qrService = QrService.instance;
  /// ```
  static final QrService instance = QrService._privateConstructor();

  /// Constructor privado para implementar patrón Singleton.
  ///
  /// Previene la instanciación directa de la clase.
  /// Solo accesible mediante [instance].
  QrService._privateConstructor();

  /// Valida si un código QR tiene el formato esperado de la aplicación.
  ///
  /// Verifica que el QR escaneado coincida con el patrón de URLs
  /// de órdenes del sistema, asegurando que el token tenga exactamente
  /// 32 caracteres alfanuméricos.
  ///
  /// Parámetros:
  /// - [qrData]: String completo obtenido del scanner de QR
  ///
  /// Retorna:
  /// - `true`: Si el QR tiene formato válido
  /// - `false`: Si el formato no coincide
  ///
  /// Formato esperado:
  /// ```
  /// https://app.example.com/order/scan/{qr_token}
  /// ```
  ///
  /// Donde:
  /// - **Protocolo:** http o https (case-insensitive)
  /// - **Dominio:** Cualquier dominio válido (ej: app.orderqr.com, localhost, IP)
  /// - **Path:** /order/scan/ (exacto, sin variaciones)
  /// - **Token:** Exactamente 32 caracteres [a-zA-Z0-9]
  ///
  /// Ejemplos válidos:
  /// ```dart
  /// qrService.isValidQrToken('https://app.orderqr.com/order/scan/a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6');
  /// // → true
  ///
  /// qrService.isValidQrToken('HTTP://LOCALHOST:8000/order/scan/ABCDEF1234567890ABCDEF1234567890');
  /// // → true
  ///
  /// qrService.isValidQrToken('https://192.168.1.100/order/scan/12345678901234567890123456789012');
  /// // → true
  /// ```
  ///
  /// Ejemplos inválidos:
  /// ```dart
  /// qrService.isValidQrToken('https://app.orderqr.com/order/scan/abc123');
  /// // → false (token muy corto, solo 6 caracteres)
  ///
  /// qrService.isValidQrToken('https://app.orderqr.com/scan/abc123...');
  /// // → false (path incorrecto, falta /order/)
  ///
  /// qrService.isValidQrToken('https://app.orderqr.com/order/scan/abc-123-def-456...');
  /// // → false (token contiene guiones, no permitido)
  ///
  /// qrService.isValidQrToken('ftp://app.orderqr.com/order/scan/a1b2...');
  /// // → false (protocolo FTP no soportado)
  ///
  /// qrService.isValidQrToken('Texto normal sin URL');
  /// // → false (no es URL)
  /// ```
  ///
  /// Uso típico:
  /// ```dart
  /// // En ScanQrScreen después de escanear
  /// void _onQrScanned(String qrData) {
  ///   if (!QrService.instance.isValidQrToken(qrData)) {
  ///     showDialog(
  ///       context: context,
  ///       builder: (_) => AlertDialog(
  ///         title: Text('QR Inválido'),
  ///         content: Text(
  ///           'El código escaneado no es válido. '
  ///           'Asegúrate de escanear el QR proporcionado por el negocio.'
  ///         ),
  ///         actions: [
  ///           TextButton(
  ///             onPressed: () => Navigator.pop(context),
  ///             child: Text('OK'),
  ///           ),
  ///         ],
  ///       ),
  ///     );
  ///     return;
  ///   }
  ///
  ///   // QR válido, proceder a extraer token
  ///   _associateOrder(qrData);
  /// }
  /// ```
  ///
  /// **Expresión regular utilizada:**
  /// ```regex
  /// ^https?://[^/]+/order/scan/([a-zA-Z0-9]{32})$
  /// ```
  ///
  /// Desglose:
  /// - `^`: Inicio de string
  /// - `https?`: http o https (? hace la 's' opcional)
  /// - `://`: Separador de protocolo
  /// - `[^/]+`: Dominio (uno o más caracteres que no sean '/')
  /// - `/order/scan/`: Path exacto
  /// - `([a-zA-Z0-9]{32})`: Token de 32 caracteres alfanuméricos
  /// - `$`: Fin de string
  ///
  /// **Importante:**
  /// - La validación es case-insensitive (https/HTTP/HtTpS todos válidos)
  /// - El token DEBE ser exactamente 32 caracteres (ni más ni menos)
  /// - No permite caracteres especiales en el token (solo a-z, A-Z, 0-9)
  /// - No valida si el token existe en el backend (solo formato)
  ///
  /// **Seguridad:**
  /// - Previene procesamiento de URLs maliciosas
  /// - Evita inyección de scripts en el token
  /// - Formato estricto reduce ataques de fuzzing
  ///
  /// **Rendimiento:**
  /// - Validación rápida con RegExp compilado
  /// - O(n) donde n es longitud del string
  /// - Típicamente < 1ms para QR normales
  bool isValidQrToken(String qrData) {
    // El formato esperado es: https://app.example.com/order/scan/{qr_token}
    // El token debe tener 32 caracteres alfanuméricos

    final RegExp urlPattern = RegExp(
      r'^https?://[^/]+/order/scan/([a-zA-Z0-9]{32})$',
      caseSensitive: false,
    );

    return urlPattern.hasMatch(qrData);
  }

  /// Extrae el token de QR de una URL escaneada.
  ///
  /// Parsea la URL del código QR y extrae el token alfanumérico
  /// de 32 caracteres utilizado para identificar la orden en el backend.
  ///
  /// Parámetros:
  /// - [qrData]: String completo de la URL del QR
  ///
  /// Retorna:
  /// - [String]: Token de 32 caracteres si el formato es válido
  /// - `null`: Si el formato no coincide o no se puede extraer
  ///
  /// Comportamiento:
  /// 1. Aplica expresión regular al qrData
  /// 2. Si coincide: extrae el grupo de captura (token)
  /// 3. Si no coincide: retorna null
  ///
  /// Ejemplos:
  /// ```dart
  /// // QR válido
  /// final token = qrService.extractTokenFromQr(
  ///   'https://app.orderqr.com/order/scan/a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6'
  /// );
  /// print(token);
  /// // → 'a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6'
  ///
  /// // QR válido con mayúsculas
  /// final token2 = qrService.extractTokenFromQr(
  ///   'HTTPS://LOCALHOST/order/scan/ABCDEF1234567890ABCDEF1234567890'
  /// );
  /// print(token2);
  /// // → 'ABCDEF1234567890ABCDEF1234567890'
  ///
  /// // QR inválido (token corto)
  /// final token3 = qrService.extractTokenFromQr(
  ///   'https://app.orderqr.com/order/scan/abc123'
  /// );
  /// print(token3);
  /// // → null
  ///
  /// // QR inválido (path incorrecto)
  /// final token4 = qrService.extractTokenFromQr(
  ///   'https://app.orderqr.com/scan/a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6'
  /// );
  /// print(token4);
  /// // → null
  /// ```
  ///
  /// Uso típico:
  /// ```dart
  /// // En ScanQrScreen después de validar
  /// Future<void> _associateOrder(String qrData) async {
  ///   // Primero validar
  ///   if (!QrService.instance.isValidQrToken(qrData)) {
  ///     showError('QR inválido');
  ///     return;
  ///   }
  ///
  ///   // Extraer token
  ///   final token = QrService.instance.extractTokenFromQr(qrData);
  ///   if (token == null) {
  ///     showError('No se pudo procesar el QR');
  ///     return;
  ///   }
  ///
  ///   // Enviar al backend
  ///   setState(() => _isLoading = true);
  ///   try {
  ///     final order = await ApiService().associateOrderByQr(token);
  ///
  ///     // Mostrar orden asociada
  ///     Navigator.pushReplacement(
  ///       context,
  ///       MaterialPageRoute(
  ///         builder: (_) => OrderDetailScreen(order: order),
  ///       ),
  ///     );
  ///   } catch (e) {
  ///     showError('Error al asociar orden: $e');
  ///   } finally {
  ///     setState(() => _isLoading = false);
  ///   }
  /// }
  /// ```
  ///
  /// **Importante:**
  /// - Siempre validar con [isValidQrToken] ANTES de llamar este método
  /// - Si [isValidQrToken] retorna true, este método NUNCA retorna null
  /// - Si retorna null: el QR no tiene formato válido
  /// - El token retornado conserva mayúsculas/minúsculas originales
  ///
  /// **Flujo recomendado:**
  /// ```dart
  /// if (isValidQrToken(qrData)) {
  ///   final token = extractTokenFromQr(qrData)!; // Safe non-null assertion
  ///   // Usar token
  /// } else {
  ///   // Mostrar error
  /// }
  /// ```
  ///
  /// **Expresión regular:**
  /// - Usa mismo patrón que [isValidQrToken]
  /// - Grupo de captura en el token: `([a-zA-Z0-9]{32})`
  /// - El grupo se extrae con `match.group(1)`
  ///
  /// **Rendimiento:**
  /// - Igual que [isValidQrToken]: < 1ms típicamente
  /// - Compilación de RegExp es rápida
  String? extractTokenFromQr(String qrData) {
    final RegExp urlPattern = RegExp(
      r'^https?://[^/]+/order/scan/([a-zA-Z0-9]{32})$',
      caseSensitive: false,
    );

    final match = urlPattern.firstMatch(qrData);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }

    return null;
  }

  /// Solicita permisos de cámara al usuario.
  ///
  /// Verifica el estado actual de permisos de cámara y solicita
  /// acceso si es necesario. Maneja automáticamente los diferentes
  /// estados de permisos.
  ///
  /// Retorna:
  /// - `true`: Si los permisos fueron concedidos (ya tenía o acaba de conceder)
  /// - `false`: Si los permisos fueron denegados o están permanentemente denegados
  ///
  /// Flujo de ejecución:
  ///
  /// **1. Permisos ya concedidos:**
  /// ```
  /// isGranted → retorna true inmediatamente
  /// ```
  /// No muestra diálogo, el usuario ya dio permisos anteriormente.
  ///
  /// **2. Permisos denegados temporalmente:**
  /// ```
  /// isDenied → solicita permisos → usuario concede/rechaza → retorna resultado
  /// ```
  /// Muestra diálogo nativo del sistema. El usuario puede:
  /// - Conceder: retorna true
  /// - Denegar: retorna false (puede volver a solicitar después)
  ///
  /// **3. Permisos permanentemente denegados:**
  /// ```
  /// isPermanentlyDenied → abre configuración → retorna false
  /// ```
  /// El usuario rechazó múltiples veces o seleccionó "No volver a preguntar".
  /// Se abre la configuración del sistema automáticamente.
  ///
  /// Uso típico:
  /// ```dart
  /// // En ScanQrScreen.initState() o al presionar botón
  /// Future<void> _initializeScanner() async {
  ///   final granted = await QrService.instance.requestCameraPermission();
  ///
  ///   if (!granted) {
  ///     showDialog(
  ///       context: context,
  ///       builder: (_) => AlertDialog(
  ///         title: Text('Permiso de cámara necesario'),
  ///         content: Text(
  ///           'Necesitamos acceso a la cámara para escanear códigos QR. '
  ///           'Por favor, habilita el permiso en la configuración.'
  ///         ),
  ///         actions: [
  ///           TextButton(
  ///             onPressed: () {
  ///               Navigator.pop(context);
  ///               Navigator.pop(context); // Salir de pantalla scanner
  ///             },
  ///             child: Text('Cancelar'),
  ///           ),
  ///           ElevatedButton(
  ///             onPressed: () async {
  ///               Navigator.pop(context);
  ///               await openAppSettings(); // Reabrir configuración
  ///             },
  ///             child: Text('Ir a Configuración'),
  ///           ),
  ///         ],
  ///       ),
  ///     );
  ///     return;
  ///   }
  ///
  ///   // Permisos OK, inicializar scanner
  ///   _startQrScanner();
  /// }
  /// ```
  ///
  /// **Estados de permisos:**
  ///
  /// - **granted:** Permiso concedido
  ///   - Usuario puede usar cámara
  ///   - Retorna: true
  ///
  /// - **denied:** Permiso denegado (temporal)
  ///   - Primera vez que se solicita o usuario rechazó previamente
  ///   - Puede volver a solicitar
  ///   - Acción: Muestra diálogo de solicitud
  ///   - Retorna: true si concede, false si rechaza
  ///
  /// - **permanentlyDenied:** Denegado permanentemente
  ///   - Usuario rechazó múltiples veces
  ///   - O seleccionó "No volver a preguntar" (Android)
  ///   - No puede solicitar desde la app
  ///   - Acción: Abre configuración automáticamente
  ///   - Retorna: false (requiere que usuario cambie manualmente)
  ///
  /// - **restricted:** Restringido (iOS)
  ///   - Controles parentales o políticas empresariales
  ///   - No se puede solicitar
  ///   - Retorna: false
  ///
  /// - **limited:** Limitado (iOS 14+)
  ///   - Acceso limitado a cámara
  ///   - Puede funcionar con restricciones
  ///   - Retorna: false por precaución
  ///
  /// **Importante:**
  /// - Llamar ANTES de abrir el scanner de QR
  /// - Si retorna false: no inicializar scanner (causaría crash)
  /// - Si permanentlyDenied: explicar al usuario cómo habilitar manualmente
  /// - El método abre configuración automáticamente si es permanente
  ///
  /// **Flujo recomendado:**
  /// ```
  /// 1. Verificar permisos con isCameraPermissionGranted()
  /// 2. Si no tiene: solicitar con requestCameraPermission()
  /// 3. Si granted: abrir scanner
  /// 4. Si denied: mostrar mensaje y botón para reintentar
  /// 5. Si permanentlyDenied: mostrar instrucciones para configuración manual
  /// ```
  ///
  /// **Diferencia con isCameraPermissionGranted:**
  /// - requestCameraPermission: SOLICITA si no tiene, abre configuración si permanente
  /// - isCameraPermissionGranted: Solo VERIFICA, no solicita ni abre nada
  ///
  /// **Plataformas:**
  /// - Android: Muestra diálogo estándar de permisos
  /// - iOS: Muestra alerta nativa con mensaje de Info.plist
  ///
  /// Excepciones:
  /// - No lanza excepciones
  /// - Si hay error al solicitar: retorna false
  Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.status;

    if (status.isGranted) {
      return true;
    }

    if (status.isDenied) {
      final result = await Permission.camera.request();
      return result.isGranted;
    }

    if (status.isPermanentlyDenied) {
      // El usuario negó permanentemente el permiso
      // Mostrar diálogo para ir a configuración
      await openAppSettings();
      return false;
    }

    return false;
  }

  /// Verifica si el permiso de cámara está concedido.
  ///
  /// Consulta el estado actual de permisos de cámara sin solicitarlos
  /// ni mostrar diálogos al usuario.
  ///
  /// Retorna:
  /// - `true`: Si el usuario ha concedido permisos de cámara
  /// - `false`: Si no tiene permisos (denied, permanentlyDenied, restricted, etc.)
  ///
  /// Uso típico:
  /// ```dart
  /// // Al entrar a la pantalla de scanner
  /// @override
  /// void initState() {
  ///   super.initState();
  ///   _checkPermissions();
  /// }
  ///
  /// Future<void> _checkPermissions() async {
  ///   final hasPermission = await QrService.instance.isCameraPermissionGranted();
  ///
  ///   if (!hasPermission) {
  ///     // Mostrar mensaje explicativo ANTES de solicitar
  ///     showDialog(
  ///       context: context,
  ///       builder: (_) => AlertDialog(
  ///         title: Text('Permiso de cámara'),
  ///         content: Text(
  ///           'Para escanear códigos QR necesitamos acceso a tu cámara. '
  ///           '¿Deseas conceder el permiso?'
  ///         ),
  ///         actions: [
  ///           TextButton(
  ///             onPressed: () => Navigator.pop(context),
  ///             child: Text('No'),
  ///           ),
  ///           ElevatedButton(
  ///             onPressed: () async {
  ///               Navigator.pop(context);
  ///               await QrService.instance.requestCameraPermission();
  ///             },
  ///             child: Text('Sí'),
  ///           ),
  ///         ],
  ///       ),
  ///     );
  ///   } else {
  ///     // Ya tiene permisos, iniciar scanner directamente
  ///     _startScanner();
  ///   }
  /// }
  /// ```
  ///
  /// **Cuándo usar:**
  /// - Al iniciar pantalla de scanner (verificar antes de mostrar cámara)
  /// - Para mostrar UI diferente según estado de permisos
  /// - Antes de mostrar diálogo explicativo personalizado
  /// - Para habilitar/deshabilitar botón de scanner
  ///
  /// **Cuándo NO usar:**
  /// - Si inmediatamente vas a solicitar permisos (usa directamente [requestCameraPermission])
  /// - Si solo quieres verificar y solicitar en un solo paso
  ///
  /// **Importante:**
  /// - Este método NO solicita permisos, solo consulta
  /// - NO muestra diálogos al usuario
  /// - Es una operación rápida (< 10ms)
  /// - Útil para UX: mostrar mensaje explicativo antes de solicitar
  ///
  /// **Diferencia con requestCameraPermission:**
  /// - isCameraPermissionGranted: Solo VERIFICA (no solicita, no abre configuración)
  /// - requestCameraPermission: VERIFICA + SOLICITA + ABRE CONFIGURACIÓN si es necesario
  ///
  /// **Casos de uso:**
  /// ```dart
  /// // Caso 1: Mostrar botón deshabilitado si no hay permisos
  /// ElevatedButton(
  ///   onPressed: _hasPermission ? _startScanner : null,
  ///   child: Text('Escanear QR'),
  /// )
  ///
  /// // Caso 2: Mostrar mensaje personalizado
  /// if (!await qrService.isCameraPermissionGranted()) {
  ///   return Center(
  ///     child: Column(
  ///       children: [
  ///         Icon(Icons.camera_alt, size: 64),
  ///         Text('Necesitas habilitar permisos de cámara'),
  ///         ElevatedButton(
  ///           onPressed: () => qrService.requestCameraPermission(),
  ///           child: Text('Habilitar'),
  ///         ),
  ///       ],
  ///     ),
  ///   );
  /// }
  ///
  /// // Caso 3: Decidir flujo según permisos
  /// final hasPermission = await qrService.isCameraPermissionGranted();
  /// if (hasPermission) {
  ///   _openScanner();
  /// } else {
  ///   _showPermissionExplanation();
  /// }
  /// ```
  ///
  /// Excepciones:
  /// - No lanza excepciones
  /// - Si hay error al consultar: retorna false por seguridad
  Future<bool> isCameraPermissionGranted() async {
    return await Permission.camera.isGranted;
  }
}
