/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: location_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de geolocalización
 * - ID: 2 | Modified on: 05/12/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Agregado sistema de permisos detallado y stream de posiciones
 * - ID: 3 | Modified on: 17/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

import 'package:geolocator/geolocator.dart';

/// Estados posibles de los permisos de ubicación.
///
/// Enum que representa todos los estados que pueden tener los permisos
/// de geolocalización en el dispositivo del usuario.
///
/// **Valores:**
/// - [granted]: Permisos concedidos (always o whileInUse)
/// - [denied]: Permisos denegados temporalmente (puede volver a solicitar)
/// - [deniedForever]: Permisos denegados permanentemente (requiere configuración manual)
/// - [serviceDisabled]: Servicios de ubicación deshabilitados en el dispositivo
///
/// **Uso típico:**
/// ```dart
/// final result = await LocationService().checkAndRequestPermission();
/// switch (result.status) {
///   case LocationPermissionStatus.granted:
///     // Proceder con geolocalización
///     break;
///   case LocationPermissionStatus.denied:
///     // Mostrar mensaje explicativo y reintentar
///     break;
///   case LocationPermissionStatus.deniedForever:
///     // Redirigir a configuración del sistema
///     break;
///   case LocationPermissionStatus.serviceDisabled:
///     // Solicitar activar GPS
///     break;
/// }
/// ```
enum LocationPermissionStatus {
  /// Permisos de ubicación concedidos.
  ///
  /// El usuario ha otorgado permisos de ubicación, ya sea:
  /// - `always`: Acceso en segundo plano y primer plano
  /// - `whileInUse`: Acceso solo cuando la app está en uso
  ///
  /// Cuando este estado está activo, la app puede obtener
  /// la posición GPS del dispositivo.
  granted,

  /// Permisos de ubicación denegados temporalmente.
  ///
  /// El usuario rechazó los permisos pero aún es posible
  /// volver a solicitarlos. Este es el estado inicial
  /// antes de pedir permisos por primera vez.
  ///
  /// Acción recomendada:
  /// - Explicar por qué se necesitan los permisos
  /// - Volver a solicitar permisos
  denied,

  /// Permisos de ubicación denegados permanentemente.
  ///
  /// El usuario rechazó los permisos múltiples veces o
  /// seleccionó "No volver a preguntar" (Android).
  ///
  /// En este estado, NO es posible solicitar permisos
  /// desde la app. El usuario debe ir manualmente a
  /// la configuración del sistema.
  ///
  /// Acción recomendada:
  /// - Mostrar mensaje explicativo
  /// - Redirigir a configuración con [openLocationSettings]
  deniedForever,

  /// Servicios de ubicación deshabilitados en el dispositivo.
  ///
  /// El GPS/servicios de ubicación están desactivados
  /// a nivel del sistema operativo, independientemente
  /// de los permisos de la app.
  ///
  /// Acción recomendada:
  /// - Solicitar al usuario activar GPS
  /// - Redirigir a configuración con [openLocationSettings]
  serviceDisabled,
}

/// Resultado detallado de verificación de permisos de ubicación.
///
/// Encapsula el estado de los permisos junto con un mensaje
/// descriptivo para mostrar al usuario en caso de error.
///
/// **Propiedades:**
/// - [status]: Estado actual de los permisos
/// - [message]: Mensaje opcional para mostrar al usuario
/// - [isGranted]: Getter que indica si los permisos están concedidos
///
/// **Uso típico:**
/// ```dart
/// final result = await LocationService().checkAndRequestPermission();
///
/// if (result.isGranted) {
///   // Proceder con geolocalización
///   final position = await LocationService().getCurrentPosition();
/// } else {
///   // Mostrar mensaje de error al usuario
///   showDialog(
///     context: context,
///     content: Text(result.message ?? 'Error de permisos'),
///   );
/// }
/// ```
class LocationPermissionResult {
  /// Estado actual de los permisos de ubicación.
  ///
  /// Indica si están concedidos, denegados, denegados permanentemente
  /// o si el servicio está deshabilitado.
  final LocationPermissionStatus status;

  /// Mensaje descriptivo para mostrar al usuario.
  ///
  /// Proporciona contexto sobre el estado de los permisos:
  /// - `null`: Si los permisos están concedidos
  /// - Mensaje explicativo: Si hay algún problema
  ///
  /// Ejemplos de mensajes:
  /// - "Los servicios de ubicación están deshabilitados..."
  /// - "Necesitamos acceso a tu ubicación para mostrar negocios cercanos."
  /// - "Los permisos han sido denegados permanentemente..."
  final String? message;

  /// Constructor del resultado de permisos.
  ///
  /// Parámetros:
  /// - [status]: Estado de los permisos (obligatorio)
  /// - [message]: Mensaje descriptivo (opcional)
  LocationPermissionResult({
    required this.status,
    this.message,
  });

  /// Indica si los permisos de ubicación están concedidos.
  ///
  /// Retorna:
  /// - `true`: Si status es [LocationPermissionStatus.granted]
  /// - `false`: En cualquier otro caso
  ///
  /// Uso típico:
  /// ```dart
  /// if (result.isGranted) {
  ///   // Seguro acceder a ubicación
  /// }
  /// ```
  bool get isGranted => status == LocationPermissionStatus.granted;
}

/// Servicio singleton para gestión de geolocalización y permisos GPS.
///
/// Proporciona una interfaz completa para trabajar con la ubicación
/// del dispositivo usando el plugin `geolocator`, incluyendo:
/// - Verificación y solicitud de permisos
/// - Obtención de posición actual
/// - Streams de actualizaciones en tiempo real
/// - Cálculo de distancias entre coordenadas
/// - Acceso a configuración del sistema
///
/// **Arquitectura:**
/// - **Patrón:** Singleton (instancia única en toda la app)
/// - **Plugin:** geolocator (geolocalización multiplataforma)
/// - **Precisión:** HIGH (máxima precisión GPS disponible)
/// - **Actualización stream:** Cada 10 metros de movimiento
///
/// **Permisos Android (AndroidManifest.xml):**
/// ```xml
/// <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
/// <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
/// ```
///
/// **Permisos iOS (Info.plist):**
/// ```xml
/// <key>NSLocationWhenInUseUsageDescription</key>
/// <string>Necesitamos tu ubicación para mostrar negocios cercanos</string>
/// <key>NSLocationAlwaysUsageDescription</key>
/// <string>Necesitamos tu ubicación para notificarte sobre negocios cercanos</string>
/// ```
///
/// **Funcionalidades principales:**
/// 1. **Gestión de permisos:** Verificar, solicitar y manejar estados de permisos
/// 2. **Posición única:** Obtener ubicación actual del usuario
/// 3. **Posición en tiempo real:** Stream de actualizaciones continuas
/// 4. **Cálculo de distancias:** Medir distancia entre dos puntos GPS
/// 5. **Configuración del sistema:** Abrir ajustes de ubicación del dispositivo
/// 6. **Última posición conocida:** Obtener ubicación cacheada (más rápida)
///
/// **Estados de permisos manejados:**
/// - `granted` (always/whileInUse): Puede acceder a GPS
/// - `denied`: Puede volver a solicitar permisos
/// - `deniedForever`: Requiere configuración manual
/// - `serviceDisabled`: GPS deshabilitado en el dispositivo
///
/// **Flujo de solicitud de permisos:**
/// 1. Verificar si servicios GPS están habilitados
/// 2. Verificar estado actual de permisos
/// 3. Si ya concedidos: retornar éxito
/// 4. Si deniedForever: retornar error con mensaje
/// 5. Si denied: solicitar permisos al usuario
/// 6. Retornar resultado con estado y mensaje
///
/// **Precisión de ubicación:**
/// - **HIGH:** Precisión de ~5-10 metros (usa GPS + WiFi + celular)
/// - Consumo de batería: Medio-Alto
/// - Tiempo de adquisición: 5-30 segundos
///
/// **Uso típico:**
/// ```dart
/// final locationService = LocationService();
///
/// // Verificar y solicitar permisos
/// final permissionResult = await locationService.checkAndRequestPermission();
/// if (!permissionResult.isGranted) {
///   showError(permissionResult.message);
///   return;
/// }
///
/// // Obtener ubicación actual
/// final position = await locationService.getCurrentPosition();
/// if (position != null) {
///   print('Lat: ${position.latitude}, Lng: ${position.longitude}');
/// }
///
/// // Calcular distancia a un negocio
/// final distance = locationService.calculateDistance(
///   startLatitude: position.latitude,
///   startLongitude: position.longitude,
///   endLatitude: businessLat,
///   endLongitude: businessLng,
/// );
/// print('Distancia: ${distance.toStringAsFixed(2)} km');
///
/// // Stream de actualizaciones en tiempo real
/// locationService.getPositionStream().listen((position) {
///   updateMapMarker(position);
/// });
/// ```
///
/// **Importante:**
/// - Solicitar permisos ANTES de obtener ubicación
/// - Manejar todos los estados de permisos (no asumir granted)
/// - Validar que [Position] no sea null antes de usar
/// - En deniedForever: redirigir a configuración del sistema
/// - El stream de posiciones consume batería (usar con moderación)
///
/// **Casos de uso en la app:**
/// - Mostrar negocios cercanos ordenados por distancia
/// - Filtrar negocios en un radio específico
/// - Mostrar mapa con ubicación del usuario
/// - Calcular tiempo estimado de llegada
///
/// **Manejo de errores:**
/// - Permisos denegados: Mostrar mensaje explicativo y opción para configuración
/// - GPS deshabilitado: Pedir al usuario activar servicios de ubicación
/// - Timeout: Usar última ubicación conocida como fallback
/// - Sin señal GPS: Notificar al usuario y sugerir ir al exterior
class LocationService {
  /// Instancia única del servicio (patrón Singleton).
  ///
  /// Garantiza que solo exista una instancia de LocationService
  /// en toda la aplicación.
  static final LocationService _instance = LocationService._internal();

  /// Factory constructor que retorna la instancia singleton.
  ///
  /// Uso:
  /// ```dart
  /// final service = LocationService();
  /// ```
  factory LocationService() => _instance;

  /// Constructor privado para implementar patrón Singleton.
  ///
  /// Previene la instanciación directa de la clase.
  /// Solo accesible mediante el factory constructor.
  LocationService._internal();

  /// Verifica si los servicios de ubicación están habilitados en el dispositivo.
  ///
  /// Consulta al sistema operativo si el GPS y otros servicios de ubicación
  /// (WiFi, torres celulares) están activos.
  ///
  /// Retorna:
  /// - `true`: Servicios de ubicación habilitados
  /// - `false`: Servicios deshabilitados (GPS apagado)
  ///
  /// Uso típico:
  /// ```dart
  /// if (!await locationService.isLocationServiceEnabled()) {
  ///   showDialog(
  ///     context: context,
  ///     content: Text('Por favor, activa el GPS en la configuración'),
  ///   );
  ///   await locationService.openLocationSettings();
  /// }
  /// ```
  ///
  /// **Importante:**
  /// - Esto NO verifica permisos, solo si el GPS está encendido
  /// - En Android: verifica el estado del GPS del dispositivo
  /// - En iOS: verifica los servicios de ubicación del sistema
  /// - Llamar ANTES de solicitar permisos para mejor UX
  ///
  /// **Diferencia con permisos:**
  /// - Servicios habilitados: GPS está encendido a nivel del sistema
  /// - Permisos concedidos: La app tiene autorización para acceder al GPS
  /// - Ambos deben estar activos para obtener ubicación
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Verifica el estado actual de los permisos SIN solicitarlos.
  ///
  /// Consulta el estado de permisos de ubicación sin mostrar
  /// diálogo de solicitud al usuario.
  ///
  /// Retorna:
  /// - [LocationPermission.denied]: Sin permisos (estado inicial)
  /// - [LocationPermission.deniedForever]: Denegados permanentemente
  /// - [LocationPermission.whileInUse]: Concedidos solo en uso
  /// - [LocationPermission.always]: Concedidos siempre
  ///
  /// Uso típico:
  /// ```dart
  /// final permission = await locationService.checkPermission();
  /// if (permission == LocationPermission.deniedForever) {
  ///   // Mostrar botón para ir a configuración
  ///   showOpenSettingsButton();
  /// } else if (permission == LocationPermission.denied) {
  ///   // Mostrar explicación y solicitar permisos
  ///   await locationService.checkAndRequestPermission();
  /// }
  /// ```
  ///
  /// **Importante:**
  /// - NO solicita permisos, solo consulta
  /// - Útil para mostrar UI diferente según el estado
  /// - Para solicitar permisos, usar [checkAndRequestPermission]
  ///
  /// **Cuándo usar:**
  /// - Al iniciar la app para mostrar estado de permisos
  /// - Antes de mostrar diálogo explicativo
  /// - Para determinar si mostrar botón de configuración
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Verifica y solicita permisos de ubicación con resultado detallado.
  ///
  /// Implementa el flujo completo de solicitud de permisos:
  /// 1. Verifica si servicios de ubicación están habilitados
  /// 2. Verifica permisos actuales
  /// 3. Solicita permisos si es necesario
  /// 4. Retorna resultado con estado y mensaje para el usuario
  ///
  /// Retorna:
  /// - [LocationPermissionResult] con estado y mensaje opcional
  ///
  /// **Estados retornados:**
  ///
  /// 1. **serviceDisabled**:
  ///    - GPS deshabilitado en el dispositivo
  ///    - Mensaje: "Los servicios de ubicación están deshabilitados..."
  ///    - Acción: Redirigir a configuración
  ///
  /// 2. **granted** (sin solicitar):
  ///    - Permisos ya concedidos previamente
  ///    - Mensaje: null
  ///    - Acción: Proceder con geolocalización
  ///
  /// 3. **deniedForever** (sin solicitar):
  ///    - Permisos denegados permanentemente
  ///    - Mensaje: "Los permisos han sido denegados permanentemente..."
  ///    - Acción: Abrir configuración manual
  ///
  /// 4. **denied** (después de solicitar):
  ///    - Usuario rechazó los permisos en el diálogo
  ///    - Mensaje: "Necesitamos acceso a tu ubicación..."
  ///    - Acción: Mostrar explicación y reintentar más tarde
  ///
  /// 5. **granted** (después de solicitar):
  ///    - Usuario aceptó los permisos
  ///    - Mensaje: null
  ///    - Acción: Proceder con geolocalización
  ///
  /// Uso típico:
  /// ```dart
  /// final result = await locationService.checkAndRequestPermission();
  ///
  /// if (result.isGranted) {
  ///   // Permisos OK, obtener ubicación
  ///   final position = await locationService.getCurrentPosition();
  /// } else {
  ///   // Mostrar mensaje al usuario
  ///   ScaffoldMessenger.of(context).showSnackBar(
  ///     SnackBar(
  ///       content: Text(result.message ?? 'Error de permisos'),
  ///       action: result.status == LocationPermissionStatus.deniedForever
  ///         ? SnackBarAction(
  ///             label: 'Configuración',
  ///             onPressed: () => locationService.openLocationSettings(),
  ///           )
  ///         : null,
  ///     ),
  ///   );
  /// }
  /// ```
  ///
  /// **Flujo de ejecución:**
  /// ```
  /// ┌─────────────────────────────────┐
  /// │ checkAndRequestPermission()     │
  /// └────────────┬────────────────────┘
  ///              │
  ///              ▼
  ///     ¿GPS habilitado?
  ///         NO ──────► serviceDisabled
  ///         SÍ
  ///              │
  ///              ▼
  ///   ¿Permisos concedidos?
  ///         SÍ ──────► granted (sin solicitar)
  ///         NO
  ///              │
  ///              ▼
  ///   ¿deniedForever?
  ///         SÍ ──────► deniedForever
  ///         NO
  ///              │
  ///              ▼
  ///     Solicitar permisos
  ///              │
  ///         ┌────┴────┐
  ///         │         │
  ///    CONCEDE   RECHAZA
  ///         │         │
  ///      granted   denied/deniedForever
  /// ```
  ///
  /// **Importante:**
  /// - Llamar ANTES de cualquier operación de geolocalización
  /// - No asumir que granted significa que getCurrentPosition() funcionará
  /// - Manejar TODOS los posibles estados en la UI
  /// - Si deniedForever: solo openLocationSettings() puede solucionarlo
  ///
  /// **Buenas prácticas:**
  /// - Explicar POR QUÉ se necesita ubicación ANTES de solicitar
  /// - Si denied: no insistir inmediatamente (esperar a que usuario lo intente de nuevo)
  /// - Si deniedForever: mostrar instrucciones claras para ir a configuración
  /// - Registrar eventos de permisos para analytics
  Future<LocationPermissionResult> checkAndRequestPermission() async {
    // Primero verificar si el servicio de ubicación está habilitado
    bool serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      print('Servicios de ubicación deshabilitados');
      return LocationPermissionResult(
        status: LocationPermissionStatus.serviceDisabled,
        message:
            'Los servicios de ubicación están deshabilitados. Por favor, actívalos en la configuración de tu dispositivo.',
      );
    }

    // Verificar permisos actuales
    LocationPermission permission = await Geolocator.checkPermission();

    // Si ya están concedidos, retornar éxito
    if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
      print('Permisos de ubicación ya concedidos');
      return LocationPermissionResult(
        status: LocationPermissionStatus.granted,
      );
    }

    // Si están denegados permanentemente, no podemos solicitarlos
    if (permission == LocationPermission.deniedForever) {
      print('Permisos de ubicación denegados permanentemente');
      return LocationPermissionResult(
        status: LocationPermissionStatus.deniedForever,
        message:
            'Los permisos de ubicación han sido denegados permanentemente. Por favor, actívalos manualmente en la configuración de la aplicación.',
      );
    }

    // Solicitar permisos
    permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.denied) {
      print('Permisos de ubicación denegados');
      return LocationPermissionResult(
        status: LocationPermissionStatus.denied,
        message: 'Necesitamos acceso a tu ubicación para mostrar negocios cercanos.',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      print('Permisos de ubicación denegados permanentemente');
      return LocationPermissionResult(
        status: LocationPermissionStatus.deniedForever,
        message:
            'Los permisos de ubicación han sido denegados permanentemente. Por favor, actívalos manualmente en la configuración de la aplicación.',
      );
    }

    print('Permisos de ubicación concedidos');
    return LocationPermissionResult(
      status: LocationPermissionStatus.granted,
    );
  }

  /// Obtiene la ubicación actual del usuario con máxima precisión.
  ///
  /// Solicita la posición GPS actual del dispositivo usando precisión ALTA.
  /// Automáticamente verifica y solicita permisos antes de obtener ubicación.
  ///
  /// Retorna:
  /// - [Position]: Objeto con coordenadas y metadatos si tiene éxito
  /// - `null`: Si no hay permisos, GPS deshabilitado o error
  ///
  /// **Datos incluidos en Position:**
  /// - `latitude`: Latitud en grados decimales (-90 a 90)
  /// - `longitude`: Longitud en grados decimales (-180 a 180)
  /// - `altitude`: Altitud en metros sobre nivel del mar
  /// - `accuracy`: Precisión estimada en metros (típico: 5-50m)
  /// - `heading`: Dirección en grados (0-360, relativo al norte)
  /// - `speed`: Velocidad en metros por segundo
  /// - `speedAccuracy`: Precisión de velocidad en m/s
  /// - `timestamp`: Momento en que se obtuvo la posición
  ///
  /// Configuración:
  /// - **Precisión:** HIGH (usa GPS + WiFi + torres celulares)
  /// - **Timeout:** Sin límite (espera hasta obtener señal)
  /// - **Validación:** Verifica permisos antes de ejecutar
  ///
  /// Uso típico:
  /// ```dart
  /// final position = await locationService.getCurrentPosition();
  ///
  /// if (position != null) {
  ///   print('Ubicación: ${position.latitude}, ${position.longitude}');
  ///   print('Precisión: ±${position.accuracy.toStringAsFixed(1)}m');
  ///
  ///   // Usar en mapa
  ///   mapController.animateCamera(
  ///     CameraUpdate.newLatLng(
  ///       LatLng(position.latitude, position.longitude),
  ///     ),
  ///   );
  /// } else {
  ///   showError('No se pudo obtener tu ubicación');
  /// }
  /// ```
  ///
  /// **Flujo de ejecución:**
  /// 1. Llama a [checkAndRequestPermission] internamente
  /// 2. Si permisos granted: procede a obtener posición
  /// 3. Si no granted: retorna null con mensaje en consola
  /// 4. Usa LocationAccuracy.high para máxima precisión
  /// 5. Retorna Position con coordenadas y metadatos
  ///
  /// **Tiempo de espera:**
  /// - En exteriores con cielo despejado: 5-15 segundos
  /// - En interiores o con obstáculos: 20-60 segundos
  /// - Sin señal GPS: puede tardar indefinidamente
  ///
  /// **Importante:**
  /// - Siempre validar que el resultado NO sea null
  /// - Puede fallar incluso con permisos granted (sin señal GPS)
  /// - Consume batería mientras obtiene señal
  /// - Para ubicación rápida pero menos precisa, usar [getLastKnownPosition]
  ///
  /// **Manejo de errores:**
  /// - Sin permisos: retorna null (mensaje en consola)
  /// - GPS deshabilitado: retorna null
  /// - Timeout: capturado y retorna null
  /// - Sin señal: puede quedarse esperando indefinidamente
  ///
  /// Excepciones manejadas:
  /// - [LocationServiceDisabledException]: GPS deshabilitado
  /// - [PermissionDeniedException]: Sin permisos
  /// - [TimeoutException]: Timeout al obtener señal
  /// - Cualquier error retorna null con log en consola
  Future<Position?> getCurrentPosition() async {
    try {
      // Verificar y solicitar permisos
      final permissionResult = await checkAndRequestPermission();
      if (!permissionResult.isGranted) {
        print('No se puede obtener ubicación: ${permissionResult.message}');
        return null;
      }

      // Obtener posición actual
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      print('Ubicación actual: ${position.latitude}, ${position.longitude}');
      return position;
    } catch (e) {
      print('Error al obtener ubicación: $e');
      return null;
    }
  }

  /// Obtiene un stream de actualizaciones continuas de ubicación.
  ///
  /// Retorna un Stream que emite eventos cada vez que el usuario
  /// se mueve más de 10 metros desde la última posición registrada.
  ///
  /// Retorna:
  /// - [Stream<Position>]: Stream de posiciones GPS continuas
  ///
  /// Configuración del stream:
  /// - **Precisión:** HIGH (máxima precisión GPS)
  /// - **Filtro de distancia:** 10 metros (emite solo si movimiento >= 10m)
  /// - **Sin límite de tiempo:** Stream continuo hasta cancelación
  ///
  /// Uso típico:
  /// ```dart
  /// // Suscribirse al stream
  /// StreamSubscription<Position>? positionSubscription;
  ///
  /// positionSubscription = locationService.getPositionStream().listen(
  ///   (Position position) {
  ///     print('Nueva posición: ${position.latitude}, ${position.longitude}');
  ///     updateMapMarker(position);
  ///     recalculateNearbyBusinesses(position);
  ///   },
  ///   onError: (error) {
  ///     print('Error en stream de ubicación: $error');
  ///   },
  /// );
  ///
  /// // Cancelar cuando ya no se necesite
  /// @override
  /// void dispose() {
  ///   positionSubscription?.cancel();
  ///   super.dispose();
  /// }
  /// ```
  ///
  /// **Importante - Consumo de batería:**
  /// - El stream consume batería continuamente mientras está activo
  /// - SIEMPRE cancelar la suscripción cuando no se necesite
  /// - Cancelar en dispose() del widget
  /// - No dejar streams activos en background
  ///
  /// **Cuándo usar:**
  /// - Seguimiento en tiempo real en mapa
  /// - Actualizar distancia a destino mientras el usuario camina
  /// - Geofencing (detectar entrada/salida de áreas)
  /// - Aplicaciones de navegación
  ///
  /// **Cuándo NO usar:**
  /// - Solo necesitas ubicación una vez (usa [getCurrentPosition])
  /// - App en background (viola políticas de batería)
  /// - Actualizaciones muy frecuentes (usa filtro de distancia mayor)
  ///
  /// **Filtro de distancia:**
  /// - 10 metros: Balance entre precisión y actualizaciones
  /// - Menor (1-5m): Más eventos, más batería, más preciso
  /// - Mayor (50-100m): Menos eventos, ahorra batería, menos preciso
  ///
  /// **Permisos requeridos:**
  /// - Android: ACCESS_FINE_LOCATION
  /// - iOS: whileInUse mínimo (always para background)
  ///
  /// Excepciones del stream:
  /// - [PermissionDeniedException]: Sin permisos
  /// - [LocationServiceDisabledException]: GPS deshabilitado
  /// - Se emiten por onError del stream
  Stream<Position> getPositionStream() {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Actualizar cada 10 metros
    );

    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  /// Calcula la distancia entre dos puntos geográficos.
  ///
  /// Utiliza la fórmula del Haversine para calcular la distancia
  /// más corta sobre la superficie de la Tierra (gran círculo).
  ///
  /// Parámetros:
  /// - [startLatitude]: Latitud del punto inicial en grados decimales
  /// - [startLongitude]: Longitud del punto inicial en grados decimales
  /// - [endLatitude]: Latitud del punto final en grados decimales
  /// - [endLongitude]: Longitud del punto final en grados decimales
  ///
  /// Retorna:
  /// - [double]: Distancia en kilómetros (km)
  ///
  /// Uso típico:
  /// ```dart
  /// // Calcular distancia del usuario a un negocio
  /// final userPosition = await locationService.getCurrentPosition();
  ///
  /// final distance = locationService.calculateDistance(
  ///   startLatitude: userPosition!.latitude,
  ///   startLongitude: userPosition.longitude,
  ///   endLatitude: business.latitude,
  ///   endLongitude: business.longitude,
  /// );
  ///
  /// print('Distancia: ${distance.toStringAsFixed(2)} km');
  ///
  /// // Ordenar negocios por distancia
  /// businesses.sort((a, b) {
  ///   final distA = calculateDistance(...);
  ///   final distB = calculateDistance(...);
  ///   return distA.compareTo(distB);
  /// });
  /// ```
  ///
  /// **Rangos típicos:**
  /// - 0.0 - 0.1 km: Muy cerca (0-100 metros)
  /// - 0.1 - 1.0 km: Cerca (100m - 1km)
  /// - 1.0 - 5.0 km: Distancia media
  /// - 5.0+ km: Lejos
  ///
  /// **Precisión:**
  /// - Muy precisa para distancias cortas (<100km)
  /// - Asume Tierra esférica (error <0.5% para distancias largas)
  /// - No considera elevación (solo distancia horizontal)
  ///
  /// **Fórmula Haversine:**
  /// Calcula el arco de círculo más corto entre dos puntos
  /// en una esfera, considerando la curvatura de la Tierra.
  ///
  /// **Importante:**
  /// - Validar que las coordenadas sean válidas antes de llamar
  /// - Latitud: -90 a 90 grados
  /// - Longitud: -180 a 180 grados
  /// - El resultado está en KILÓMETROS (no metros)
  ///
  /// **Conversiones útiles:**
  /// ```dart
  /// // Kilómetros a metros
  /// final meters = distance * 1000;
  ///
  /// // Kilómetros a millas
  /// final miles = distance * 0.621371;
  /// ```
  double calculateDistance({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    return Geolocator.distanceBetween(
          startLatitude,
          startLongitude,
          endLatitude,
          endLongitude,
        ) /
        1000; // Convertir metros a kilómetros
  }

  /// Abre la pantalla de configuración de ubicación del dispositivo.
  ///
  /// Redirige al usuario a la configuración del sistema donde puede:
  /// - Activar/desactivar GPS y servicios de ubicación
  /// - Modificar permisos de ubicación de la app
  /// - Cambiar modo de ubicación (alta precisión, ahorro batería, etc.)
  ///
  /// Retorna:
  /// - `true`: Si la configuración se abrió exitosamente
  /// - `false`: Si no se pudo abrir (plataforma no soportada o error)
  ///
  /// Uso típico:
  /// ```dart
  /// // Cuando permisos están deniedForever
  /// final result = await locationService.checkAndRequestPermission();
  ///
  /// if (result.status == LocationPermissionStatus.deniedForever) {
  ///   showDialog(
  ///     context: context,
  ///     builder: (context) => AlertDialog(
  ///       title: Text('Permisos necesarios'),
  ///       content: Text(result.message!),
  ///       actions: [
  ///         TextButton(
  ///           onPressed: () => Navigator.pop(context),
  ///           child: Text('Cancelar'),
  ///         ),
  ///         ElevatedButton(
  ///           onPressed: () async {
  ///             Navigator.pop(context);
  ///             await locationService.openLocationSettings();
  ///           },
  ///           child: Text('Ir a Configuración'),
  ///         ),
  ///       ],
  ///     ),
  ///   );
  /// }
  ///
  /// // Cuando GPS está deshabilitado
  /// if (result.status == LocationPermissionStatus.serviceDisabled) {
  ///   final opened = await locationService.openLocationSettings();
  ///   if (opened) {
  ///     print('Configuración abierta, esperando que usuario active GPS');
  ///   }
  /// }
  /// ```
  ///
  /// **Pantallas abiertas por plataforma:**
  ///
  /// **Android:**
  /// - Settings > Location
  /// - Permite activar/desactivar GPS
  /// - Permite cambiar modo de ubicación
  /// - Para permisos de app: Settings > Apps > [App] > Permissions
  ///
  /// **iOS:**
  /// - Settings > Privacy > Location Services
  /// - Permite activar/desactivar Location Services
  /// - Permite cambiar permisos de la app específica
  ///
  /// **Importante:**
  /// - NO cierra la app actual (la deja en background)
  /// - El usuario debe volver manualmente a la app
  /// - Al volver, verificar nuevamente los permisos
  /// - No hay callback cuando el usuario regresa
  ///
  /// **Flujo recomendado:**
  /// ```
  /// 1. Detectar deniedForever o serviceDisabled
  /// 2. Mostrar diálogo explicativo
  /// 3. Usuario toca "Ir a Configuración"
  /// 4. Abrir configuración con openLocationSettings()
  /// 5. Usuario modifica configuración
  /// 6. Usuario regresa a la app (manualmente)
  /// 7. App detecta regreso (onResume/didChangeAppLifecycleState)
  /// 8. Verificar permisos nuevamente
  /// ```
  ///
  /// **Cuándo usar:**
  /// - LocationPermissionStatus.deniedForever
  /// - LocationPermissionStatus.serviceDisabled
  /// - Usuario solicita cambiar permisos manualmente
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  /// Obtiene la última ubicación conocida del dispositivo.
  ///
  /// Retorna la última posición GPS que el sistema tiene cacheada,
  /// sin activar el GPS ni esperar nueva señal. Es mucho más rápido
  /// que [getCurrentPosition] pero puede estar desactualizada.
  ///
  /// Retorna:
  /// - [Position]: Última posición conocida si existe
  /// - `null`: Si no hay posición cacheada o error
  ///
  /// **Características:**
  /// - **Velocidad:** Instantáneo (< 100ms)
  /// - **Batería:** Sin consumo (no activa GPS)
  /// - **Precisión:** Puede estar desactualizada (minutos/horas/días)
  /// - **Disponibilidad:** Depende del cache del sistema
  ///
  /// Uso típico:
  /// ```dart
  /// // Mostrar ubicación rápida mientras se obtiene la actual
  /// final lastPosition = await locationService.getLastKnownPosition();
  /// if (lastPosition != null) {
  ///   // Mostrar mapa en última ubicación conocida
  ///   mapController.moveCamera(
  ///     CameraUpdate.newLatLng(
  ///       LatLng(lastPosition.latitude, lastPosition.longitude),
  ///     ),
  ///   );
  ///
  ///   // Mostrar indicador de "Actualizando ubicación..."
  ///   setState(() => isUpdatingLocation = true);
  /// }
  ///
  /// // Obtener ubicación actual (más lenta pero precisa)
  /// final currentPosition = await locationService.getCurrentPosition();
  /// if (currentPosition != null) {
  ///   // Actualizar mapa con ubicación precisa
  ///   mapController.animateCamera(
  ///     CameraUpdate.newLatLng(
  ///       LatLng(currentPosition.latitude, currentPosition.longitude),
  ///     ),
  ///   );
  ///   setState(() => isUpdatingLocation = false);
  /// }
  /// ```
  ///
  /// **Cuándo la posición puede estar desactualizada:**
  /// - Usuario se movió desde la última vez que se usó GPS
  /// - Dispositivo estuvo apagado o en modo avión
  /// - Hace mucho que no se usa ubicación
  /// - Nunca se ha obtenido ubicación en este dispositivo
  ///
  /// **Cuándo usar:**
  /// - Mostrar ubicación inicial mientras se carga la actual
  /// - Fallback si getCurrentPosition() falla o tarda mucho
  /// - Aplicaciones que no requieren precisión exacta
  /// - Reducir consumo de batería cuando precisión no es crítica
  ///
  /// **Cuándo NO usar:**
  /// - Navegación en tiempo real
  /// - Cálculo de distancias precisas
  /// - Geofencing (detección de áreas)
  /// - Cuando la precisión es crítica
  ///
  /// **Importante:**
  /// - Siempre validar que NO sea null
  /// - Verificar timestamp para saber qué tan antigua es
  /// - Considerar usar como fallback, no como fuente principal
  /// - El cache lo gestiona el sistema operativo (no la app)
  ///
  /// **Verificar antigüedad:**
  /// ```dart
  /// final lastPos = await getLastKnownPosition();
  /// if (lastPos != null) {
  ///   final age = DateTime.now().difference(lastPos.timestamp);
  ///   if (age.inMinutes < 5) {
  ///     // Ubicación reciente, confiable
  ///   } else {
  ///     // Muy antigua, mejor obtener nueva
  ///   }
  /// }
  /// ```
  ///
  /// Excepciones manejadas:
  /// - Cualquier error retorna null
  /// - Se registra en consola para debugging
  Future<Position?> getLastKnownPosition() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (e) {
      print('No se pudo obtener última ubicación conocida: $e');
      return null;
    }
  }
}
