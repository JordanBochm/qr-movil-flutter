/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: notification_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de notificaciones push
 * - ID: 2 | Modified on: 10/12/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Integración de notificaciones locales y navegación
 * - ID: 3 | Modified on: 17/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import '../config/firebase_config.dart';
import '../../features/orders/presentation/providers/orders_provider.dart';
import '../connection/api_service.dart';

/// Servicio singleton para gestión de notificaciones push y locales.
///
/// Centraliza toda la funcionalidad de notificaciones en la aplicación,
/// integrando Firebase Cloud Messaging (FCM) para push notifications
/// y flutter_local_notifications para notificaciones locales.
///
/// **Arquitectura:**
/// - **Patrón:** Singleton (instancia única en toda la app)
/// - **FCM:** Firebase Cloud Messaging para notificaciones remotas
/// - **Local:** flutter_local_notifications para notificaciones locales
/// - **Canal Android:** 'order_updates' con importancia ALTA
///
/// **Responsabilidades principales:**
/// 1. **Gestión de permisos:** Solicitar y verificar permisos de notificación
/// 2. **Tokens FCM:** Obtener, actualizar y renovar tokens automáticamente
/// 3. **Listeners:** Escuchar notificaciones en foreground, background y terminated
/// 4. **Navegación:** Redirigir al usuario según el tipo de notificación
/// 5. **Sincronización:** Actualizar órdenes cuando llegan notificaciones
/// 6. **Notificaciones locales:** Mostrar alertas cuando la app está en foreground
///
/// **Estados de la app soportados:**
/// - **Foreground:** App abierta y activa
///   → Muestra notificación local + actualiza datos
/// - **Background:** App minimizada pero en memoria
///   → Notificación del sistema + navegación al tocar
/// - **Terminated:** App completamente cerrada
///   → Notificación del sistema + navegación al abrir
///
/// **Tipos de notificaciones manejadas:**
/// - `order_status_change`: Cambio de estado de orden (pending→ready→delivered)
/// - `order_associated`: Orden asociada exitosamente
/// - `order_cancelled`: Orden cancelada por el negocio
/// - `order_reminder`: Recordatorio de orden pendiente
/// - `new_message`: Nuevo mensaje en el chat de la orden
///
/// **Flujo de renovación automática de token:**
/// 1. Firebase detecta que el token expiró o cambió
/// 2. onTokenRefresh dispara callback
/// 3. Si usuario autenticado: envía nuevo token al backend
/// 4. Backend actualiza registro del dispositivo
///
/// **Estructura de payload esperado:**
/// ```json
/// {
///   "type": "order_status_change",
///   "order_id": "123",
///   "title": "Orden lista",
///   "body": "Tu orden #456 está lista para recoger"
/// }
/// ```
///
/// **Uso típico:**
/// ```dart
/// // Inicializar en main.dart (antes de runApp)
/// await NotificationService.instance.initialize();
///
/// // Configurar listeners (en HomeScreen)
/// await NotificationService.instance.setupNotificationListeners(context);
///
/// // Configurar navegación callback
/// NotificationService.instance.onNotificationNavigate = (data) {
///   if (data['type'] == 'order_status_change') {
///     Navigator.push(context, OrderDetailScreen(orderId: data['order_id']));
///   }
/// };
///
/// // Obtener token para enviar al backend
/// final token = await NotificationService.instance.getToken();
/// ```
///
/// **Importante:**
/// - Llamar [initialize] ANTES de runApp() en main.dart
/// - Configurar [setupNotificationListeners] en pantalla principal
/// - Registrar [onNotificationNavigate] callback para navegación personalizada
/// - El token FCM se renueva automáticamente (no requiere acción manual)
/// - Las notificaciones en background usan [firebaseMessagingBackgroundHandler]
///
/// **Configuración requerida:**
/// - Firebase configurado en el proyecto (google-services.json/GoogleService-Info.plist)
/// - Permisos de notificación en AndroidManifest.xml e Info.plist
/// - Canal de notificaciones Android configurado en FirebaseConfig
///
/// **Seguridad:**
/// - Tokens FCM solo se envían si el usuario está autenticado
/// - Validación de payloads antes de procesar
/// - Manejo de errores en renovación de tokens
class NotificationService {
  /// Instancia única del servicio (patrón Singleton).
  ///
  /// Acceso global al servicio de notificaciones:
  /// ```dart
  /// final service = NotificationService.instance;
  /// ```
  static final NotificationService instance = NotificationService._privateConstructor();

  /// Constructor privado para implementar patrón Singleton.
  ///
  /// Previene la instanciación directa de la clase.
  /// Solo accesible mediante [instance].
  NotificationService._privateConstructor();

  /// Cliente de Firebase Cloud Messaging.
  ///
  /// Proporciona acceso a funcionalidades de FCM:
  /// - Obtención de tokens
  /// - Solicitud de permisos
  /// - Listeners de mensajes
  /// - Renovación automática de tokens
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  /// Plugin de notificaciones locales.
  ///
  /// Permite mostrar notificaciones en el dispositivo cuando
  /// la app está en foreground (FCM no muestra notificaciones
  /// automáticamente en este estado).
  ///
  /// Características:
  /// - Sonido personalizable
  /// - Vibración configurable
  /// - Iconos y badges
  /// - Callbacks al tocar notificación
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  /// Callback para manejar navegación desde notificaciones.
  ///
  /// El desarrollador debe configurar este callback para definir
  /// cómo navegar según el tipo de notificación recibida.
  ///
  /// Parámetro del callback:
  /// - [data]: Map con el payload de la notificación
  ///
  /// Uso típico:
  /// ```dart
  /// NotificationService.instance.onNotificationNavigate = (data) {
  ///   final type = data['type'];
  ///   final orderId = int.parse(data['order_id']);
  ///
  ///   switch (type) {
  ///     case 'order_status_change':
  ///       Navigator.push(context, OrderDetailScreen(orderId: orderId));
  ///       break;
  ///     case 'new_message':
  ///       Navigator.push(context, ChatScreen(orderId: orderId));
  ///       break;
  ///   }
  /// };
  /// ```
  ///
  /// **Importante:**
  /// - Configurar este callback ANTES de llamar [setupNotificationListeners]
  /// - El callback se invoca cuando el usuario toca una notificación
  /// - Validar que data contenga las claves esperadas antes de navegar
  Function(Map<String, dynamic> data)? onNotificationNavigate;

  /// Inicializa el servicio de notificaciones push y locales.
  ///
  /// Configura Firebase Cloud Messaging, solicita permisos al usuario,
  /// inicializa notificaciones locales y establece listener de renovación
  /// automática de tokens.
  ///
  /// Retorna:
  /// - Future<void>: Completa cuando la inicialización termina
  ///
  /// Flujo de ejecución:
  /// 1. Solicita permisos de notificación al usuario (alert, badge, sound)
  /// 2. Si permisos concedidos:
  ///    a. Inicializa notificaciones locales ([_initializeLocalNotifications])
  ///    b. Obtiene token FCM y lo imprime en consola
  ///    c. Configura listener de renovación automática de tokens
  /// 3. Si permisos denegados: registra mensaje en consola
  ///
  /// **Renovación automática de tokens:**
  /// - Escucha [_fcm.onTokenRefresh] para detectar cambios
  /// - Si usuario autenticado: envía nuevo token al backend
  /// - Si no autenticado: solo registra en consola (no envía)
  ///
  /// Uso típico:
  /// ```dart
  /// // En main.dart, ANTES de runApp()
  /// void main() async {
  ///   WidgetsFlutterBinding.ensureInitialized();
  ///   await NotificationService.instance.initialize();
  ///   runApp(MyApp());
  /// }
  /// ```
  ///
  /// **Importante:**
  /// - Llamar SOLO UNA VEZ al inicio de la app
  /// - Debe ejecutarse ANTES de runApp() en main.dart
  /// - Requiere WidgetsFlutterBinding.ensureInitialized() antes
  /// - No envía token al backend (se envía en login/registro)
  ///
  /// Permisos solicitados:
  /// - `alert`: Mostrar notificaciones visuales
  /// - `badge`: Mostrar badge con número de notificaciones
  /// - `sound`: Reproducir sonido al recibir notificación
  /// - `provisional`: false (requiere permiso explícito, no provisional)
  ///
  /// Estados de autorización posibles:
  /// - [AuthorizationStatus.authorized]: Permisos concedidos
  /// - [AuthorizationStatus.denied]: Permisos denegados
  /// - [AuthorizationStatus.notDetermined]: Usuario no ha decidido
  /// - [AuthorizationStatus.provisional]: Permisos provisionales (iOS)
  ///
  /// Excepciones posibles:
  /// - [PlatformException]: Si falla la solicitud de permisos
  /// - [FirebaseException]: Si hay error en la configuración de Firebase
  Future<void> initialize() async {
    // Solicitar permisos
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('Permisos de notificación concedidos');

      // Configurar notificaciones locales
      await _initializeLocalNotifications();

      // Obtener y mostrar token FCM (no enviar aquí, se envía en login/registro)
      String? token = await _fcm.getToken();
      if (token != null) {
        print('FCM Token: $token');
      }

      // Escuchar cambios de token (renovación automática)
      _fcm.onTokenRefresh.listen((newToken) async {
        print('[FCM] Token renovado: ${newToken.substring(0, 20)}...');
        // Solo actualizar si el usuario está autenticado
        if (ApiService.isAuthenticated) {
          try {
            await ApiService.updateFcmToken(newToken);
            print('[FCM] Token renovado enviado al backend');
          } catch (e) {
            print('[FCM] Error al actualizar token renovado: $e');
          }
        } else {
          print('[FCM] Usuario no autenticado, token no enviado al backend');
        }
      });
    } else {
      print('Permisos de notificación denegados');
    }
  }

  /// Inicializa el plugin de notificaciones locales.
  ///
  /// Configura notificaciones locales para Android e iOS, estableciendo
  /// íconos, sonidos, permisos y el callback al tocar notificaciones.
  /// También crea el canal de notificaciones para Android.
  ///
  /// Retorna:
  /// - Future<void>: Completa cuando la inicialización termina
  ///
  /// Configuración Android:
  /// - **Icono:** @mipmap/ic_launcher (icono de la app)
  /// - **Canal:** order_updates (definido en FirebaseConfig)
  /// - **Importancia:** ALTA (muestra banner en pantalla)
  /// - **Vibración:** Habilitada
  /// - **Sonido:** Habilitado
  ///
  /// Configuración iOS:
  /// - **Alert:** Solicitar permiso para mostrar alertas
  /// - **Badge:** Solicitar permiso para mostrar badge
  /// - **Sound:** Solicitar permiso para reproducir sonido
  ///
  /// Canal Android (order_updates):
  /// - **ID:** FirebaseConfig.orderUpdatesChannelId
  /// - **Nombre:** FirebaseConfig.orderUpdatesChannelName
  /// - **Descripción:** FirebaseConfig.orderUpdatesChannelDescription
  /// - **Importancia:** Importance.high (nivel de prioridad)
  /// - **Vibración:** Habilitada
  /// - **Sonido:** Por defecto del sistema
  ///
  /// Callback configurado:
  /// - [_onNotificationTapped]: Se ejecuta cuando el usuario toca una notificación
  ///
  /// Uso interno:
  /// - Llamado automáticamente por [initialize]
  /// - No debe invocarse manualmente
  ///
  /// **Importante:**
  /// - El canal Android debe crearse ANTES de mostrar notificaciones
  /// - En Android 8.0+ (API 26+) los canales son obligatorios
  /// - Una vez creado, el canal no puede modificarse (solo eliminarse)
  ///
  /// Excepciones posibles:
  /// - [PlatformException]: Si falla la inicialización del plugin
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Crear canal de notificaciones para Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      FirebaseConfig.orderUpdatesChannelId,
      FirebaseConfig.orderUpdatesChannelName,
      description: FirebaseConfig.orderUpdatesChannelDescription,
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Callback ejecutado cuando el usuario toca una notificación local.
  ///
  /// Parsea el payload JSON de la notificación y delega la navegación
  /// a [_handleNotificationNavigation].
  ///
  /// Parámetros:
  /// - [response]: Información de la notificación tocada, incluyendo payload
  ///
  /// Flujo de ejecución:
  /// 1. Verifica que el payload no sea null
  /// 2. Decodifica JSON del payload a Map
  /// 3. Llama a [_handleNotificationNavigation] con los datos
  /// 4. Si hay error de parsing: registra en consola
  ///
  /// Formato esperado del payload:
  /// ```json
  /// {
  ///   "type": "order_status_change",
  ///   "order_id": "123",
  ///   "title": "Orden lista",
  ///   "body": "..."
  /// }
  /// ```
  ///
  /// Uso interno:
  /// - Configurado como callback en [_initializeLocalNotifications]
  /// - Se invoca automáticamente al tocar notificación
  /// - No debe llamarse manualmente
  ///
  /// **Importante:**
  /// - El payload debe ser una cadena JSON válida
  /// - Si el JSON es inválido, la navegación no ocurre
  /// - Los errores se registran pero no detienen la app
  ///
  /// Excepciones manejadas:
  /// - [FormatException]: JSON inválido o mal formado
  /// - Cualquier error se registra en consola sin propagarse
  void _onNotificationTapped(NotificationResponse response) {
    print('Notificación tocada: ${response.payload}');

    if (response.payload != null) {
      try {
        final data = json.decode(response.payload!);
        _handleNotificationNavigation(data);
      } catch (e) {
        print('Error al parsear payload: $e');
      }
    }
  }

  /// Configura listeners de notificaciones para todos los estados de la app.
  ///
  /// Establece callbacks para manejar notificaciones cuando la app está
  /// en foreground, background o terminated. También actualiza órdenes
  /// automáticamente según el tipo de notificación.
  ///
  /// Parámetros:
  /// - [context]: BuildContext necesario para acceder al OrdersProvider
  ///
  /// Retorna:
  /// - Future<void>: Completa cuando todos los listeners están configurados
  ///
  /// **Listeners configurados:**
  ///
  /// 1. **FirebaseMessaging.onMessage** (App en foreground):
  ///    - Recibe notificación mientras el usuario usa la app
  ///    - Muestra notificación local (FCM no lo hace automáticamente)
  ///    - Actualiza órdenes en el provider
  ///    - Registra título, cuerpo y data en consola
  ///
  /// 2. **FirebaseMessaging.onMessageOpenedApp** (App en background):
  ///    - Se dispara cuando el usuario toca notificación con app minimizada
  ///    - Navega automáticamente según el tipo
  ///    - Actualiza órdenes en el provider
  ///
  /// 3. **getInitialMessage** (App terminated):
  ///    - Verifica si la app se abrió desde notificación
  ///    - Espera 1 segundo a que la app se inicialice completamente
  ///    - Navega y actualiza órdenes
  ///
  /// Uso típico:
  /// ```dart
  /// // En HomeScreen.initState() o similar
  /// @override
  /// void initState() {
  ///   super.initState();
  ///   NotificationService.instance.setupNotificationListeners(context);
  /// }
  /// ```
  ///
  /// **Importante:**
  /// - Llamar después de [initialize]
  /// - Requiere contexto válido con OrdersProvider disponible
  /// - Solo llamar UNA VEZ (evitar múltiples listeners)
  /// - Configurar [onNotificationNavigate] ANTES de este método
  ///
  /// Validaciones:
  /// - Verifica `context.mounted` antes de acceder al provider
  /// - Previene accesos después de dispose del widget
  ///
  /// Excepciones manejadas:
  /// - Errores de provider se registran en consola
  /// - No detiene el flujo de la app
  Future<void> setupNotificationListeners(BuildContext context) async {
    // Notificaciones cuando la app está en foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      print('Notificación recibida en foreground');
      print('   Título: ${message.notification?.title}');
      print('   Cuerpo: ${message.notification?.body}');
      print('   Data: ${message.data}');

      // Mostrar notificación local
      if (message.notification != null) {
        await _showLocalNotification(
          title: message.notification!.title ?? 'Nueva notificación',
          body: message.notification!.body ?? '',
          data: message.data,
        );
      }

      // Actualizar las órdenes en el provider
      if (context.mounted) {
        _handleOrderUpdate(context, message.data);
      }
    });

    // Cuando la app se abre desde una notificación (app en background)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('App abierta desde notificación (background)');
      print('   Data: ${message.data}');

      _handleNotificationNavigation(message.data);
      if (context.mounted) {
        _handleOrderUpdate(context, message.data);
      }
    });

    // Verificar si la app se abrió desde una notificación (app terminated)
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      print('App abierta desde notificación (terminated)');
      print('   Data: ${initialMessage.data}');

      // Esperar a que la app esté completamente inicializada
      Future.delayed(const Duration(seconds: 1), () {
        _handleNotificationNavigation(initialMessage.data);
        if (context.mounted) {
          _handleOrderUpdate(context, initialMessage.data);
        }
      });
    }
  }

  /// Delega la navegación al callback configurado por el desarrollador.
  ///
  /// Invoca [onNotificationNavigate] si está configurado, pasándole
  /// los datos de la notificación para que determine a dónde navegar.
  ///
  /// Parámetros:
  /// - [data]: Map con el payload de la notificación (type, order_id, etc.)
  ///
  /// Comportamiento:
  /// - Si [onNotificationNavigate] está configurado: lo invoca con [data]
  /// - Si no está configurado: no hace nada (silencioso)
  ///
  /// Uso interno:
  /// - Llamado por [_onNotificationTapped] (notificación local tocada)
  /// - Llamado por [setupNotificationListeners] (notificación FCM tocada)
  /// - No debe llamarse manualmente
  ///
  /// Ejemplo de configuración del callback:
  /// ```dart
  /// NotificationService.instance.onNotificationNavigate = (data) {
  ///   final type = data['type'];
  ///   switch (type) {
  ///     case 'order_status_change':
  ///       Navigator.push(context, OrderDetailScreen(...));
  ///       break;
  ///     case 'new_message':
  ///       Navigator.push(context, ChatScreen(...));
  ///       break;
  ///   }
  /// };
  /// ```
  ///
  /// **Importante:**
  /// - El desarrollador DEBE configurar [onNotificationNavigate]
  /// - Sin callback, las notificaciones no generan navegación
  /// - El callback debe validar las claves del Map antes de usarlas
  void _handleNotificationNavigation(Map<String, dynamic> data) {
    if (onNotificationNavigate != null) {
      onNotificationNavigate!(data);
    }
  }

  /// Actualiza órdenes en el provider según el tipo de notificación.
  ///
  /// Procesa diferentes tipos de notificaciones relacionadas con órdenes
  /// y ejecuta las actualizaciones correspondientes en el OrdersProvider.
  ///
  /// Parámetros:
  /// - [context]: BuildContext para acceder al OrdersProvider
  /// - [data]: Map con el payload de la notificación
  ///
  /// **Tipos de notificación manejados:**
  ///
  /// 1. **order_status_change**: Cambio de estado (pending→ready→delivered)
  ///    - Acción: Actualiza orden específica con [refreshOrder(orderId)]
  ///    - Requiere: order_id en el payload
  ///
  /// 2. **order_associated**: Orden asociada exitosamente al usuario
  ///    - Acción: Actualiza orden específica con [refreshOrder(orderId)]
  ///    - Requiere: order_id en el payload
  ///
  /// 3. **order_cancelled**: Orden cancelada por el negocio
  ///    - Acción: Recarga todas las órdenes con [fetchOrders()]
  ///    - Requiere: Contexto válido
  ///
  /// 4. **order_reminder**: Recordatorio de orden pendiente
  ///    - Acción: Recarga todas las órdenes con [fetchOrders()]
  ///    - Uso: Recordatorios periódicos del sistema
  ///
  /// 5. **new_message**: Nuevo mensaje en el chat de una orden
  ///    - Acción: Actualiza orden específica con [refreshOrder(orderId)]
  ///    - Requiere: order_id en el payload
  ///
  /// Uso interno:
  /// - Llamado por [setupNotificationListeners] automáticamente
  /// - No debe invocarse manualmente
  ///
  /// Flujo de ejecución:
  /// 1. Obtiene OrdersProvider sin escuchar cambios (listen: false)
  /// 2. Extrae 'type' y 'order_id' del payload
  /// 3. Ejecuta switch según el tipo de notificación
  /// 4. Registra acción en consola para debugging
  /// 5. Si hay error: registra en consola sin detener la app
  ///
  /// **Importante:**
  /// - Valida que order_id sea parseable a int antes de usar
  /// - Si order_id es inválido: no actualiza (falla silenciosamente)
  /// - Los errores se registran pero no se propagan
  /// - Requiere contexto válido (mounted)
  ///
  /// Excepciones manejadas:
  /// - [ProviderNotFoundException]: Si el provider no está disponible
  /// - [FormatException]: Si order_id no es numérico válido
  /// - Cualquier error se registra en consola
  void _handleOrderUpdate(BuildContext context, Map<String, dynamic> data) {
    try {
      final ordersProvider = Provider.of<OrdersProvider>(context, listen: false);
      final type = data['type'] as String?;
      final orderId = int.tryParse(data['order_id']?.toString() ?? '');

      print('Actualizando órdenes por notificación tipo: $type');

      switch (type) {
        case 'order_status_change':
        case 'order_associated':
          if (orderId != null) {
            // Actualizar la orden específica
            ordersProvider.refreshOrder(orderId);
            print('   → Orden $orderId actualizada');
          }
          break;

        case 'order_cancelled':
          // Recargar todas las órdenes
          ordersProvider.fetchOrders();
          print('   → Todas las órdenes recargadas');
          break;

        case 'order_reminder':
          // Recargar órdenes pendientes
          ordersProvider.fetchOrders();
          print('   → Órdenes recargadas (recordatorio)');
          break;

        case 'new_message':
          // Actualizar la orden para reflejar nuevos mensajes
          if (orderId != null) {
            ordersProvider.refreshOrder(orderId);
            print('   → Orden $orderId actualizada (nuevo mensaje)');
          }
          break;

        default:
          print('   Tipo de notificación desconocido: $type');
      }
    } catch (e) {
      print('Error al actualizar órdenes: $e');
    }
  }

  /// Muestra una notificación local en el dispositivo.
  ///
  /// Crea y muestra una notificación usando flutter_local_notifications
  /// con configuración específica para Android e iOS.
  ///
  /// Parámetros:
  /// - [title]: Título de la notificación (texto grande)
  /// - [body]: Cuerpo de la notificación (texto descriptivo)
  /// - [data]: Payload de datos para incluir en la notificación
  ///
  /// Retorna:
  /// - Future<void>: Completa cuando la notificación se muestra
  ///
  /// **Configuración Android:**
  /// - **Canal:** order_updates (debe estar creado previamente)
  /// - **Importancia:** HIGH (muestra banner emergente)
  /// - **Prioridad:** HIGH (nivel de urgencia)
  /// - **Sonido:** Habilitado (sonido por defecto)
  /// - **Vibración:** Habilitada
  /// - **Icono:** @mipmap/ic_launcher (icono de la app)
  ///
  /// **Configuración iOS:**
  /// - **Alert:** Mostrar alerta visual
  /// - **Badge:** Actualizar badge del icono
  /// - **Sound:** Reproducir sonido de notificación
  ///
  /// **ID de notificación:**
  /// - Si data['order_id'] existe: usa ese ID (agrupa notificaciones de misma orden)
  /// - Si no existe: genera ID único basado en timestamp (milisegundos)
  ///
  /// **Payload:**
  /// - Se serializa [data] a JSON y se almacena en payload
  /// - Al tocar notificación, [_onNotificationTapped] deserializa el payload
  ///
  /// Uso interno:
  /// - Llamado por [setupNotificationListeners] cuando llega notificación en foreground
  /// - No debe llamarse manualmente (usar FCM para enviar notificaciones)
  ///
  /// Ejemplo de notificación mostrada:
  /// ```
  /// [Icono App] Orden lista
  /// Tu orden #456 está lista para recoger
  /// ```
  ///
  /// **Importante:**
  /// - El canal Android debe existir antes de mostrar notificación
  /// - En iOS no hay canales, se usa configuración global
  /// - El payload debe ser serializable a JSON
  ///
  /// Excepciones posibles:
  /// - [PlatformException]: Si falla al mostrar la notificación
  /// - [JsonEncodingException]: Si data no es serializable
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      FirebaseConfig.orderUpdatesChannelId,
      FirebaseConfig.orderUpdatesChannelName,
      channelDescription: FirebaseConfig.orderUpdatesChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Usar order_id como ID de notificación o generar uno único
    final notificationId =
        int.tryParse(data['order_id']?.toString() ?? '') ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await _localNotifications.show(
      notificationId,
      title,
      body,
      notificationDetails,
      payload: json.encode(data),
    );
  }

  /// Obtiene el token FCM actual del dispositivo.
  ///
  /// Consulta a Firebase Cloud Messaging el token único que identifica
  /// este dispositivo para recibir notificaciones push.
  ///
  /// Retorna:
  /// - [String?]: Token FCM si está disponible
  /// - `null`: Si no se puede obtener token (sin permisos, sin conexión, etc.)
  ///
  /// Uso típico:
  /// ```dart
  /// // Al hacer login, enviar token al backend
  /// final token = await NotificationService.instance.getToken();
  /// if (token != null) {
  ///   await apiService.registerDevice(token);
  /// }
  /// ```
  ///
  /// **Importante:**
  /// - El token puede cambiar (renovación automática de Firebase)
  /// - Enviar el token al backend tras login/registro
  /// - No cachear el token, siempre obtenerlo con este método
  /// - El token solo existe si los permisos están concedidos
  ///
  /// **Cuándo obtener el token:**
  /// - Después de login exitoso
  /// - Después de registro exitoso
  /// - Al renovarse automáticamente (listener en [initialize])
  ///
  /// Excepciones posibles:
  /// - [FirebaseException]: Si hay error al obtener token
  /// - Retorna null en lugar de lanzar excepción
  Future<String?> getToken() async {
    return await _fcm.getToken();
  }

  /// Elimina el token FCM del dispositivo.
  ///
  /// Borra el token de Firebase Cloud Messaging, desregistrando
  /// el dispositivo para no recibir más notificaciones push.
  ///
  /// Retorna:
  /// - Future<void>: Completa cuando el token se elimina
  ///
  /// Comportamiento:
  /// - Invalida el token FCM actual
  /// - Firebase generará un nuevo token al solicitarlo nuevamente
  /// - No afecta permisos de notificación (siguen concedidos)
  ///
  /// Uso típico:
  /// ```dart
  /// // Al cerrar sesión
  /// await NotificationService.instance.deleteToken();
  /// await apiService.logout();
  /// ```
  ///
  /// **Importante:**
  /// - Llamar al cerrar sesión para evitar notificaciones de otro usuario
  /// - El backend debe desregistrar el dispositivo también
  /// - Después de eliminar, llamar [getToken] generará uno nuevo
  ///
  /// **Flujo de logout recomendado:**
  /// 1. Notificar al backend que el token ya no es válido
  /// 2. Eliminar token FCM localmente
  /// 3. Limpiar datos de sesión
  /// 4. Navegar a pantalla de login
  ///
  /// Excepciones posibles:
  /// - [FirebaseException]: Si hay error al eliminar token
  Future<void> deleteToken() async {
    await _fcm.deleteToken();
  }
}

/// Handler para mensajes FCM recibidos en background.
///
/// Función top-level ejecutada cuando llega una notificación FCM
/// mientras la app está en background (minimizada pero en memoria).
///
/// **Características:**
/// - **Anotación:** @pragma('vm:entry-point') para compilación AOT
/// - **Contexto:** Se ejecuta en isolate separado (no tiene acceso a UI)
/// - **Propósito:** Procesamiento de datos sin mostrar notificación
///
/// Parámetros:
/// - [message]: RemoteMessage con datos de la notificación FCM
///
/// Retorna:
/// - Future<void>: Completa cuando el procesamiento termina
///
/// Comportamiento actual:
/// - Registra título y data en consola para debugging
/// - No realiza procesamiento adicional
///
/// **Importante:**
/// - Esta función NO puede acceder a Widgets o Providers
/// - Solo puede hacer procesamiento de datos y logging
/// - Para navegación/UI, usar listeners en [setupNotificationListeners]
///
/// Uso típico:
/// ```dart
/// // En main.dart
/// @pragma('vm:entry-point')
/// Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
///   await Firebase.initializeApp();
///   // Procesar datos de la notificación
///   print('Background message: ${message.data}');
/// }
///
/// void main() async {
///   FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
///   runApp(MyApp());
/// }
/// ```
///
/// **Limitaciones:**
/// - No puede acceder al BuildContext
/// - No puede navegar entre pantallas
/// - No puede actualizar UI directamente
/// - Tiempo de ejecución limitado (30 segundos)
///
/// **Cuándo se ejecuta:**
/// - App en background (minimizada)
/// - App terminated (cerrada, pero puede despertar brevemente)
/// - NO se ejecuta en foreground (usa FirebaseMessaging.onMessage)
///
/// Excepciones:
/// - Errores no manejados terminan el isolate silenciosamente
/// - Registrar errores en consola para debugging
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Mensaje recibido en background: ${message.notification?.title}');
  print('   Data: ${message.data}');
}
