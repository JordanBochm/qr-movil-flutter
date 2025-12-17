/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: api_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de API
 * - ID: 2 | Modified on: 16/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Corrección de nomenclatura y lógica híbrida de respuestas
 * - ID: 3 | Modified on: 16/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

import 'dart:io' show Platform;
import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../../features/orders/data/models/order.dart';
import '../../features/auth/data/models/mobile_user.dart';
import '../../features/businesses/data/models/business.dart';

/// Servicio centralizado para comunicación con la API del backend Laravel.
///
/// Proporciona una interfaz unificada para todas las operaciones HTTP
/// hacia el servidor, incluyendo gestión de órdenes, negocios, dispositivos
/// y notificaciones. Utiliza Dio como cliente HTTP con configuración
/// institucional predefinida.
///
/// **Funcionalidades principales:**
/// - Registro y autenticación de dispositivos móviles
/// - Gestión completa de órdenes (asociar, listar, detalles)
/// - Consulta de negocios (todos, cercanos, búsqueda)
/// - Actualización de tokens FCM para notificaciones
/// - Manejo robusto de respuestas híbridas (lista directa o encapsulada)
///
/// **Configuración:**
/// - Cliente HTTP: Dio con timeouts y headers institucionales
/// - URL base: Configurable en [ApiConfig]
/// - Headers automáticos: Device-ID, Authorization (Bearer token)
/// - Manejo de errores centralizado
///
/// **Uso de métodos estáticos:**
/// Todos los métodos son estáticos para acceso global sin instanciación.
/// El cliente Dio se comparte entre todas las peticiones.
///
/// **Ejemplo de uso:**
/// ```dart
/// // Configurar autenticación
/// ApiService.setAuthToken('eyJhbGc...');
/// ApiService.setDeviceId('uuid-device-123');
///
/// // Obtener órdenes
/// final orders = await ApiService.getOrders(status: 'active');
///
/// // Consultar negocios cercanos
/// final businesses = await ApiService.getNearbyBusinesses(
///   latitude: 19.4326,
///   longitude: -99.1332,
///   radius: 5.0,
/// );
/// ```
class ApiService {
  /// Cliente HTTP Dio compartido con configuración base del proyecto.
  ///
  /// Configuración incluye:
  /// - Base URL del backend Laravel
  /// - Timeouts de conexión y recepción
  /// - Headers por defecto (Content-Type, Accept)
  /// - Headers dinámicos (Authorization, X-Device-ID)
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.BASE_URL,
      connectTimeout: ApiConfig.CONNECTION_TIMEOUT,
      receiveTimeout: ApiConfig.RECEIVE_TIMEOUT,
      headers: ApiConfig.HEADERS,
    ),
  );

  /// Identificador único del dispositivo móvil actual.
  ///
  /// Se configura mediante [setDeviceId] y se incluye automáticamente
  /// en el header `X-Device-ID` de todas las peticiones.
  static String? _deviceId;

  /// Token JWT de autenticación del usuario actual.
  ///
  /// Se configura mediante [setAuthToken] y se incluye automáticamente
  /// en el header `Authorization: Bearer {token}` de todas las peticiones.
  static String? _authToken;

  /// Configura el identificador del dispositivo en todas las peticiones HTTP.
  ///
  /// Añade el header `X-Device-ID` a todas las peticiones subsecuentes
  /// del cliente Dio. El backend utiliza este header para vincular
  /// órdenes y datos al dispositivo específico.
  ///
  /// Parámetros:
  /// - [deviceId]: UUID o identificador único del dispositivo
  ///
  /// Uso típico:
  /// - Al iniciar la app, tras obtener/generar el UUID del dispositivo
  /// - Una sola vez por sesión de la aplicación
  ///
  /// **Importante:** Debe configurarse antes de cualquier petición que
  /// requiera identificación del dispositivo.
  static void setDeviceId(String deviceId) {
    _deviceId = deviceId;
    _dio.options.headers['X-Device-ID'] = deviceId;
  }

  /// Configura el token JWT de autenticación en todas las peticiones HTTP.
  ///
  /// Añade o remueve el header `Authorization: Bearer {token}` según
  /// el valor proporcionado. Todas las peticiones subsecuentes incluirán
  /// automáticamente este header.
  ///
  /// Parámetros:
  /// - [token]: Token JWT obtenido tras login exitoso, o `null` para removerlo
  ///
  /// Comportamiento:
  /// - Si [token] no es null: Añade header `Authorization: Bearer {token}`
  /// - Si [token] es null: Remueve header `Authorization`
  /// - Registra en console la acción realizada (para debugging)
  ///
  /// Uso típico:
  /// - Tras login exitoso: `setAuthToken(authResponse.token)`
  /// - Al cerrar sesión: `setAuthToken(null)`
  /// - Al refrescar token: `setAuthToken(newToken)`
  static void setAuthToken(String? token) {
    _authToken = token;
    if (token != null) {
      _dio.options.headers['Authorization'] = 'Bearer $token';
      print('Token configurado en ApiService: ${token.substring(0, 10)}...');
    } else {
      _dio.options.headers.remove('Authorization');
      print('Token removido de ApiService');
    }
  }

  /// Verifica si existe un token de autenticación configurado.
  ///
  /// Retorna:
  /// - `true`: Si hay token JWT válido configurado
  /// - `false`: Si no hay token o fue removido
  ///
  /// Uso típico:
  /// - Validar antes de peticiones que requieren autenticación
  /// - Verificar estado de sesión
  static bool get isAuthenticated => _authToken != null;

  /// Obtiene el token JWT actualmente configurado.
  ///
  /// Retorna:
  /// - Token JWT como [String] si existe
  /// - `null` si no hay token configurado
  static String? get authToken => _authToken;

  /// Proporciona acceso directo al cliente Dio para casos especiales.
  ///
  /// **Advertencia:** Usar solo cuando los métodos estándar del servicio
  /// no cubran la necesidad específica. El uso directo puede saltarse
  /// el manejo de errores centralizado.
  static Dio get dio => _dio;

  // ===========================================================================
  // REGISTRO Y AUTENTICACIÓN
  // ===========================================================================

  /// Registra un nuevo dispositivo móvil en el sistema backend.
  ///
  /// Crea un registro de dispositivo en el backend con información técnica
  /// del hardware y software. Opcionalmente vincula un token FCM para
  /// notificaciones push.
  ///
  /// Parámetros:
  /// - [deviceId]: UUID único del dispositivo (obligatorio)
  /// - [fcmToken]: Token FCM para notificaciones push (opcional)
  /// - [deviceType]: Tipo de dispositivo ('android' o 'ios') (obligatorio)
  /// - [deviceModel]: Modelo del dispositivo (ej: 'Pixel 6', 'iPhone 13') (opcional)
  /// - [osVersion]: Versión del sistema operativo (ej: 'Android 13', 'iOS 16.2') (opcional)
  /// - [appVersion]: Versión de la aplicación (ej: '1.0.0') (opcional)
  ///
  /// Retorna:
  /// - [MobileUser]: Objeto con datos del usuario móvil registrado
  ///
  /// Excepciones:
  /// - [Exception]: Si el registro falla o el backend retorna error
  /// - [DioException]: Transformada a Exception con mensaje descriptivo
  ///
  /// Comportamiento:
  /// 1. Envía petición POST al endpoint de registro
  /// 2. Valida respuesta exitosa (status 200 + success: true)
  /// 3. Deserializa datos del usuario móvil
  /// 4. Retorna objeto [MobileUser]
  ///
  /// **Importante:** Este método NO configura automáticamente el deviceId
  /// en headers. Debe llamarse a [setDeviceId] por separado.
  static Future<MobileUser> registerDevice({
    required String deviceId,
    String? fcmToken,
    required String deviceType,
    String? deviceModel,
    String? osVersion,
    String? appVersion,
  }) async {
    try {
      final response = await _dio.post(
        ApiConfig.REGISTER_DEVICE,
        data: {
          'device_id': deviceId,
          'fcm_token': fcmToken,
          'device_type': deviceType,
          'device_model': deviceModel,
          'os_version': osVersion,
          'app_version': appVersion,
        },
      );

      if (response.statusCode == 200 && response.data is Map && response.data['success'] == true) {
        return MobileUser.fromJson(response.data['data']);
      } else {
        throw Exception(response.data['message'] ?? 'Error al registrar dispositivo');
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ===========================================================================
  // ÓRDENES
  // ===========================================================================

  /// Asocia una orden a un dispositivo mediante escaneo de código QR.
  ///
  /// Vincula una orden del sistema con el dispositivo móvil actual
  /// utilizando el token único obtenido del código QR escaneado.
  /// La orden queda registrada y visible en la app del usuario.
  ///
  /// Parámetros:
  /// - [qrToken]: Token único extraído del código QR de la orden
  ///
  /// Retorna:
  /// - [Order]: Objeto completo de la orden asociada
  ///
  /// Excepciones:
  /// - [Exception]: Si el QR es inválido, la orden no existe, o ya está asociada
  /// - [DioException]: Errores de red o servidor
  ///
  /// Flujo:
  /// 1. Usuario escanea QR → extrae token
  /// 2. App llama a este método con el token
  /// 3. Backend valida token y asocia orden al dispositivo
  /// 4. Retorna datos completos de la orden
  ///
  /// **Importante:** Requiere autenticación (token JWT configurado)
  /// y deviceId válido en headers.
  static Future<Order> associateOrder(String qrToken) async {
    try {
      final response = await _dio.post(
        ApiConfig.ASSOCIATE_ORDER,
        data: {'qr_token': qrToken},
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final orderData = response.data['data'];
        if (orderData == null) throw Exception('No se recibieron datos de la orden');
        return Order.fromJson(orderData);
      } else {
        throw Exception(response.data['message'] ?? 'Error al asociar orden');
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Obtiene lista de órdenes del usuario actual con filtros y paginación.
  ///
  /// Consulta las órdenes asociadas al dispositivo/usuario autenticado,
  /// con opción de filtrar por estado y paginar resultados.
  ///
  /// Parámetros:
  /// - [status]: Estado de las órdenes a filtrar (opcional)
  ///   - Valores comunes: 'pending', 'active', 'delivered', 'cancelled'
  ///   - Si es null, retorna todas las órdenes sin filtro
  /// - [page]: Número de página (default: 1)
  /// - [perPage]: Cantidad de órdenes por página (default: 20, máx: 100)
  ///
  /// Retorna:
  /// - Lista de [Order]: Órdenes que cumplen los criterios
  /// - Lista vacía: Si no hay órdenes o la respuesta es inválida
  ///
  /// Excepciones:
  /// - [DioException]: Errores de red o servidor
  ///
  /// Comportamiento especial:
  /// - Utiliza [_extractListFromResponse] para manejar respuestas
  ///   en formato directo `[...]` o encapsulado `{data: {...}}`
  /// - Si el backend retorna formato inesperado, retorna lista vacía
  ///   en lugar de lanzar excepción (modo fail-safe)
  ///
  /// **Importante:** Requiere autenticación activa.
  static Future<List<Order>> getOrders({
    String? status,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final response = await _dio.get(
        ApiConfig.GET_ORDERS,
        queryParameters: {
          'page': page,
          'per_page': perPage,
          if (status != null) 'status': status,
        },
      );

      // --- LÓGICA HÍBRIDA PARA ÓRDENES ---
      List<dynamic> ordersJson = _extractListFromResponse(response.data, 'orders');

      return ordersJson.map((json) => Order.fromJson(json)).toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Obtiene detalles completos de una orden específica por su ID.
  ///
  /// Consulta toda la información de una orden, incluyendo:
  /// - Datos básicos (ID, token QR, estado)
  /// - Historial de cambios de estado
  /// - Items de la orden
  /// - Información del negocio asociado
  ///
  /// Parámetros:
  /// - [orderId]: ID numérico de la orden a consultar
  ///
  /// Retorna:
  /// - [Order]: Objeto con datos completos de la orden
  ///
  /// Excepciones:
  /// - [Exception]: Si la orden no existe o no pertenece al usuario
  /// - [DioException]: Errores de red o servidor
  ///
  /// **Importante:**
  /// - Requiere autenticación
  /// - Solo retorna órdenes del usuario autenticado actual
  /// - El backend valida permisos de acceso
  static Future<Order> getOrderDetail(int orderId) async {
    try {
      final response = await _dio.get(ApiConfig.GET_ORDER_DETAIL(orderId));

      if (response.statusCode == 200 && response.data['success'] == true) {
        final orderData = response.data['data'];
        if (orderData == null) throw Exception('Datos vacíos');
        return Order.fromJson(orderData);
      } else {
        throw Exception(response.data['message'] ?? 'Error al obtener orden');
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ===========================================================================
  // NEGOCIOS (BUSINESSES)
  // ===========================================================================

  /// Obtiene lista completa de todos los negocios registrados con paginación.
  ///
  /// Consulta el catálogo completo de negocios disponibles en el sistema,
  /// sin filtros geográficos. Útil para pantalla de "Todos los negocios"
  /// o búsqueda general.
  ///
  /// Parámetros:
  /// - [page]: Número de página (default: 1)
  /// - [perPage]: Cantidad de negocios por página (default: 50, máx: 100)
  ///
  /// Retorna:
  /// - Lista de [Business]: Negocios registrados en la página solicitada
  /// - Lista vacía: Si no hay negocios o respuesta inválida
  ///
  /// Excepciones:
  /// - [DioException]: Transformada a Exception con mensaje descriptivo
  /// - [Exception]: Errores de procesamiento de datos
  ///
  /// Comportamiento especial:
  /// - Header `ngrok-skip-browser-warning: true` para desarrollo con ngrok
  /// - Logs detallados en console para debugging
  /// - Uso de [_extractListFromResponse] para manejar formatos híbridos
  ///
  /// Formatos de respuesta soportados:
  /// 1. Lista directa: `[{...}, {...}]`
  /// 2. Encapsulado simple: `{data: [{...}]}`
  /// 3. Laravel estándar: `{success: true, data: {businesses: [...]}}`
  /// 4. Paginación Laravel: `{data: {data: [...], current_page: 1, ...}}`
  static Future<List<Business>> getAllBusinesses({
    int page = 1,
    int perPage = 50,
  }) async {
    try {
      print('📋 Solicitando negocios al servidor...');
      final response = await _dio.get(
        ApiConfig.GET_ALL_BUSINESSES,
        queryParameters: {'page': page, 'per_page': perPage},
        options: Options(headers: {'ngrok-skip-browser-warning': 'true'}),
      );

      print('📦 Respuesta recibida. Tipo: ${response.data.runtimeType}');

      // --- LÓGICA HÍBRIDA PARA NEGOCIOS ---
      // Esta función auxiliar (abajo) detecta si es Lista o Mapa y extrae los datos
      List<dynamic> businessesJson = _extractListFromResponse(response.data, 'businesses');

      print('✅ ${businessesJson.length} negocios extraídos correctamente.');
      return businessesJson.map((json) => Business.fromJson(json)).toList();

    } on DioException catch (e) {
      throw _handleError(e);
    } catch (e) {
      print('🔥 Error en getAllBusinesses: $e');
      throw Exception('Error procesando datos: $e');
    }
  }

  /// Obtiene lista de negocios cercanos a una ubicación GPS específica.
  ///
  /// Consulta negocios dentro de un radio determinado desde las coordenadas
  /// proporcionadas. Útil para funcionalidad "Negocios cercanos" basada
  /// en la ubicación actual del usuario.
  ///
  /// Parámetros:
  /// - [latitude]: Latitud de la ubicación central (obligatorio)
  ///   - Rango válido: -90 a +90
  /// - [longitude]: Longitud de la ubicación central (obligatorio)
  ///   - Rango válido: -180 a +180
  /// - [radius]: Radio de búsqueda en kilómetros (default: 10.0)
  ///   - Valor recomendado: 5-20 km para áreas urbanas
  ///
  /// Retorna:
  /// - Lista de [Business]: Negocios dentro del radio especificado
  /// - Lista vacía: Si no hay negocios cercanos o respuesta inválida
  ///
  /// Excepciones:
  /// - [DioException]: Errores de red o servidor
  ///
  /// Algoritmo backend:
  /// - Utiliza cálculo de distancia Haversine
  /// - Ordena resultados por proximidad (más cercano primero)
  /// - Puede incluir campo `distance` en cada negocio
  ///
  /// **Importante:**
  /// - Requiere permisos de ubicación en el dispositivo
  /// - La precisión depende de la calidad del GPS del dispositivo
  /// - El backend puede limitar el radio máximo (ej: 50km)
  static Future<List<Business>> getNearbyBusinesses({
    required double latitude,
    required double longitude,
    double radius = 10.0,
  }) async {
    try {
      final response = await _dio.get(
        ApiConfig.GET_NEARBY_BUSINESSES,
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'radius': radius,
        },
        options: Options(headers: {'ngrok-skip-browser-warning': 'true'}),
      );

      // --- LÓGICA HÍBRIDA TAMBIÉN AQUÍ ---
      List<dynamic> businessesJson = _extractListFromResponse(response.data, 'businesses');

      return businessesJson.map((json) => Business.fromJson(json)).toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ===========================================================================
  // UTILIDADES Y AYUDAS
  // ===========================================================================

  /// Extrae lista de datos de respuestas HTTP en formatos híbridos.
  ///
  /// Función utilitaria que normaliza respuestas del backend que pueden
  /// venir en diferentes formatos (lista directa, encapsulada, paginada).
  /// Evita errores de tipo "String is not a subtype of int" al manejar
  /// estructuras JSON inconsistentes.
  ///
  /// Parámetros:
  /// - [data]: Datos de respuesta del servidor (dynamic)
  /// - [fallbackKey]: Nombre de clave alternativa para buscar la lista
  ///   (ej: 'businesses', 'orders')
  ///
  /// Retorna:
  /// - Lista dinámica extraída de la respuesta
  /// - Lista vacía si no se pudo extraer (fail-safe)
  ///
  /// Formatos soportados:
  /// 1. Lista directa: `[{...}, {...}]` → retorna la lista
  /// 2. Mapa con data directa: `{data: [...]}` → retorna data
  /// 3. Mapa con clave específica: `{data: {businesses: [...]}}` → retorna businesses
  /// 4. Paginación Laravel: `{data: {data: [...]}}` → retorna data anidada
  ///
  /// Modo fail-safe:
  /// - Si ningún patrón coincide, retorna `[]` en lugar de lanzar excepción
  /// - Registra advertencia en console para debugging
  ///
  /// **Importante:** Esta función resuelve inconsistencias entre diferentes
  /// endpoints del backend que pueden retornar formatos distintos.
  static List<dynamic> _extractListFromResponse(dynamic data, String fallbackKey) {
    // 1. Si el servidor mandó la lista directa [ ... ]
    if (data is List) {
      return data;
    }

    // 2. Si el servidor mandó un mapa { "success": true, "data": ... }
    if (data is Map) {
      // A veces la lista está en 'data'
      if (data['data'] is List) {
        return data['data'];
      }

      // A veces está anidada tipo data['businesses']
      if (data['data'] is Map && data['data'][fallbackKey] is List) {
        return data['data'][fallbackKey];
      }

      // Si el backend usa paginación de Laravel estándar (data -> data)
      if (data['data'] is Map && data['data']['data'] is List) {
        return data['data']['data'];
      }
    }

    // Si llegamos aquí, devolvemos lista vacía en lugar de romper la app
    print('⚠️ Advertencia: No se pudo extraer lista de la respuesta: $data');
    return [];
  }

  /// Actualiza el token FCM del dispositivo en el backend.
  ///
  /// Sincroniza el token de Firebase Cloud Messaging actual con el servidor
  /// para garantizar que las notificaciones push lleguen correctamente.
  /// Se debe llamar cuando el token FCM se renueva o cambia.
  ///
  /// Parámetros:
  /// - [fcmToken]: Nuevo token FCM obtenido de Firebase
  ///
  /// Comportamiento:
  /// - Envía token junto con tipo de plataforma (ios/android)
  /// - NO lanza excepciones (silencia errores)
  /// - Operación fire-and-forget (no espera confirmación)
  ///
  /// Uso típico:
  /// - Al obtener token FCM por primera vez
  /// - Cuando Firebase notifica renovación de token
  /// - Tras reinstalación de la app
  ///
  /// **Nota:** Los errores se ignoran intencionalmente para no bloquear
  /// la app si la actualización falla. El backend reintentará con el
  /// token anterior hasta recibir el nuevo.
  static Future<void> updateFcmToken(String fcmToken) async {
    try {
      await _dio.put(
        ApiConfig.UPDATE_FCM_TOKEN,
        data: {
          'fcm_token': fcmToken,
          'platform': Platform.isIOS ? 'ios' : 'android',
        },
      );
    } on DioException catch (_) {
      // Silenciar errores - no bloquear la app por esto
    }
  }

  /// Maneja y transforma excepciones de Dio en excepciones descriptivas.
  ///
  /// Extrae mensajes de error legibles desde respuestas HTTP del backend
  /// y los encapsula en excepciones [Exception] estándar.
  ///
  /// Parámetros:
  /// - [e]: Excepción de Dio capturada
  ///
  /// Retorna:
  /// - [Exception]: Con mensaje extraído del backend o genérico
  ///
  /// Prioridad de mensajes:
  /// 1. Mensaje del backend: `response.data['message']`
  /// 2. Mensaje genérico: "Error de conexión"
  ///
  /// **Nota:** Este es un manejo básico. Podría extenderse para
  /// diferenciar tipos de error (timeout, 401, 500, etc.) y retornar
  /// mensajes específicos por código de status.
  static Exception _handleError(DioException e) {
    String message = 'Error de conexión';
    // Lógica básica de errores
    if (e.response?.data is Map && e.response?.data['message'] != null) {
      message = e.response?.data['message'];
    }
    return Exception(message);
  }
}
