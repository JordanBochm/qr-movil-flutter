
/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: chat_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de chat
 * - ID: 2 | Modified on: 08/12/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Agregado manejo de errores y marcado de mensajes como leídos
 * - ID: 3 | Modified on: 17/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

import 'package:dio/dio.dart';
import '../models/chat_message.dart';
import '../../../../core/connection/api_service.dart';

/// Servicio para gestión de mensajería de chat entre usuarios y negocios.
///
/// Proporciona funcionalidades completas para la comunicación bidireccional
/// mediante chat en el contexto de órdenes específicas. Permite enviar
/// mensajes, consultar historial y marcar mensajes como leídos.
///
/// **Arquitectura:**
/// - **Cliente HTTP:** Dio (configurado en ApiService)
/// - **Autenticación:** Requiere token JWT válido
/// - **Endpoint base:** /mobile/orders/{orderId}/messages
/// - **Formato:** JSON (requests y responses)
///
/// **Funcionalidades principales:**
/// 1. **Consulta de mensajes:** Obtener historial completo de conversación
/// 2. **Envío de mensajes:** Publicar mensajes en el chat de una orden
/// 3. **Marcado como leído:** Actualizar estado de lectura de mensajes
///
/// **Contexto de uso:**
/// El chat está asociado a órdenes específicas. Cada orden tiene
/// su propio hilo de conversación entre:
/// - Usuario móvil (cliente)
/// - Negocio (vendedor/administrador)
///
/// **Flujo típico de chat:**
/// 1. Usuario asocia código QR a su orden
/// 2. Tiene pregunta sobre su orden
/// 3. Abre pantalla de detalle de orden
/// 4. Accede a la sección de chat
/// 5. Envía mensaje consultando sobre su orden
/// 6. Negocio responde desde su dashboard
/// 7. Usuario recibe notificación push
/// 8. Usuario lee respuesta y marca como leída
///
/// **Estructura de datos:**
/// - Mensajes ordenados por timestamp (más recientes primero en la UI)
/// - Cada mensaje incluye: contenido, emisor, timestamp, estado de lectura
/// - Soporte para mensajes del usuario y del negocio
///
/// **Integración con notificaciones:**
/// - Cuando llega mensaje nuevo: se dispara notificación FCM
/// - Tipo de notificación: "new_message"
/// - Payload incluye: order_id, message_preview
/// - Al abrir notificación: navega a pantalla de chat de esa orden
///
/// **Uso típico:**
/// ```dart
/// final chatService = ChatService();
///
/// // Cargar mensajes existentes
/// try {
///   final messages = await chatService.getMessages(orderId);
///   setState(() {
///     _messages = messages;
///   });
/// } catch (e) {
///   showError('Error al cargar mensajes: $e');
/// }
///
/// // Enviar mensaje
/// try {
///   final sentMessage = await chatService.sendMessage(
///     orderId,
///     'Hola, ¿a qué hora estará lista mi orden?',
///   );
///   setState(() {
///     _messages.insert(0, sentMessage);
///   });
/// } catch (e) {
///   showError('No se pudo enviar: $e');
/// }
///
/// // Marcar como leído al abrir el chat
/// await chatService.markAsRead(orderId);
/// ```
///
/// **Importante:**
/// - Requiere autenticación (token JWT en headers)
/// - Solo puede acceder a chats de órdenes propias
/// - Los mensajes son persistentes (se almacenan en el servidor)
/// - El servicio NO gestiona tiempo real (usar polling o WebSockets si se requiere)
///
/// **Manejo de errores:**
/// - Todos los métodos lanzan [Exception] en caso de error
/// - Los errores de red se capturan y traducen a mensajes user-friendly
/// - Los errores HTTP 4xx/5xx se procesan y extraen mensaje del servidor
///
/// **Seguridad:**
/// - Solo puede ver mensajes de sus propias órdenes
/// - El backend valida ownership antes de retornar mensajes
/// - Los mensajes se envían cifrados via HTTPS
///
/// **Limitaciones:**
/// - No soporta mensajes en tiempo real (requiere refresh manual o polling)
/// - No soporta multimedia (solo texto)
/// - No hay indicadores de "escribiendo..."
/// - No hay confirmación de entrega (solo de envío)
class ChatService {
  /// Obtiene el historial completo de mensajes de una orden.
  ///
  /// Consulta al backend todos los mensajes intercambiados en el chat
  /// asociado a la orden especificada. Los mensajes se retornan ordenados
  /// por timestamp.
  ///
  /// Parámetros:
  /// - [orderId]: ID numérico de la orden
  ///
  /// Retorna:
  /// - [List<ChatMessage>]: Lista de mensajes del chat (puede estar vacía)
  ///
  /// Endpoint:
  /// - GET /mobile/orders/{orderId}/messages
  ///
  /// Respuesta esperada del servidor:
  /// ```json
  /// {
  ///   "success": true,
  ///   "data": {
  ///     "messages": [
  ///       {
  ///         "id": 1,
  ///         "order_id": 123,
  ///         "sender_type": "user",
  ///         "sender_id": 456,
  ///         "message": "Hola, ¿mi orden está lista?",
  ///         "is_read": true,
  ///         "created_at": "2024-12-17T10:30:00Z"
  ///       },
  ///       {
  ///         "id": 2,
  ///         "order_id": 123,
  ///         "sender_type": "business",
  ///         "sender_id": 789,
  ///         "message": "Sí, ya puedes pasar a recogerla",
  ///         "is_read": false,
  ///         "created_at": "2024-12-17T10:35:00Z"
  ///       }
  ///     ]
  ///   },
  ///   "message": "Mensajes obtenidos exitosamente"
  /// }
  /// ```
  ///
  /// Uso típico:
  /// ```dart
  /// // En initState() de ChatScreen
  /// Future<void> _loadMessages() async {
  ///   setState(() => _isLoading = true);
  ///
  ///   try {
  ///     final messages = await ChatService().getMessages(widget.orderId);
  ///
  ///     setState(() {
  ///       _messages = messages;
  ///       _isLoading = false;
  ///     });
  ///
  ///     // Scroll al final del chat (mensaje más reciente)
  ///     _scrollToBottom();
  ///   } catch (e) {
  ///     setState(() => _isLoading = false);
  ///     showError(context, e.toString());
  ///   }
  /// }
  /// ```
  ///
  /// **Ordenamiento:**
  /// - Los mensajes vienen ordenados por created_at
  /// - En la UI típicamente se muestran en orden inverso (más recientes abajo)
  /// - O se ordenan con más recientes primero (estilo timeline)
  ///
  /// **Casos especiales:**
  /// - Orden sin mensajes: retorna lista vacía []
  /// - Orden inexistente: lanza Exception 404
  /// - Orden de otro usuario: lanza Exception 403
  ///
  /// **Importante:**
  /// - Requiere autenticación (token JWT)
  /// - Solo retorna mensajes de órdenes del usuario actual
  /// - Los mensajes no leídos se mantienen así hasta llamar [markAsRead]
  ///
  /// **Rendimiento:**
  /// - Sin paginación: puede ser lento con muchos mensajes
  /// - Considerar implementar lazy loading si el chat es muy largo
  /// - Cache en memoria para evitar recargas innecesarias
  ///
  /// Excepciones lanzadas:
  /// - [Exception]: Con mensaje descriptivo del error
  ///   - 401: "No autenticado"
  ///   - 403: "No tienes permiso para ver estos mensajes"
  ///   - 404: "Orden no encontrada"
  ///   - 500: "Error del servidor"
  ///   - Timeout: "Tiempo de conexión agotado"
  ///   - Sin conexión: "Error de conexión"
  Future<List<ChatMessage>> getMessages(int orderId) async {
    try {
      print('Obteniendo mensajes de orden $orderId...');

      final response = await ApiService.dio.get(
        '/mobile/orders/$orderId/messages',
      );

      print('Respuesta recibida: ${response.data}');

      if (response.data['success'] == true) {
        final messagesJson = response.data['data']['messages'] as List;
        final messages = messagesJson.map((json) => ChatMessage.fromJson(json)).toList();

        print('${messages.length} mensajes cargados');
        return messages;
      } else {
        print('Error: ${response.data['message']}');
        throw Exception(response.data['message'] ?? 'Error al obtener mensajes');
      }
    } on DioException catch (e) {
      print('DioException: ${e.response?.data ?? e.message}');
      throw Exception(_parseDioError(e));
    } catch (e) {
      print('Error inesperado: $e');
      rethrow;
    }
  }

  /// Envía un mensaje de texto al chat de una orden.
  ///
  /// Publica un nuevo mensaje en el hilo de conversación de la orden
  /// especificada. El mensaje será visible para el usuario y el negocio.
  ///
  /// Parámetros:
  /// - [orderId]: ID numérico de la orden
  /// - [message]: Contenido del mensaje (texto plano)
  ///
  /// Retorna:
  /// - [ChatMessage]: Objeto del mensaje recién enviado (incluye ID y timestamp)
  ///
  /// Endpoint:
  /// - POST /mobile/orders/{orderId}/messages
  ///
  /// Body de la petición:
  /// ```json
  /// {
  ///   "message": "Texto del mensaje"
  /// }
  /// ```
  ///
  /// Respuesta esperada del servidor:
  /// ```json
  /// {
  ///   "success": true,
  ///   "data": {
  ///     "id": 3,
  ///     "order_id": 123,
  ///     "sender_type": "user",
  ///     "sender_id": 456,
  ///     "message": "Texto del mensaje",
  ///     "is_read": false,
  ///     "created_at": "2024-12-17T11:00:00Z"
  ///   },
  ///   "message": "Mensaje enviado exitosamente"
  /// }
  /// ```
  ///
  /// Uso típico:
  /// ```dart
  /// // En ChatScreen al presionar botón enviar
  /// Future<void> _sendMessage() async {
  ///   final text = _textController.text.trim();
  ///
  ///   if (text.isEmpty) {
  ///     showError('Escribe un mensaje');
  ///     return;
  ///   }
  ///
  ///   setState(() => _isSending = true);
  ///
  ///   try {
  ///     final sentMessage = await ChatService().sendMessage(
  ///       widget.orderId,
  ///       text,
  ///     );
  ///
  ///     setState(() {
  ///       _messages.insert(0, sentMessage); // Agregar al inicio
  ///       _textController.clear();
  ///       _isSending = false;
  ///     });
  ///
  ///     _scrollToBottom();
  ///   } catch (e) {
  ///     setState(() => _isSending = false);
  ///     showError(context, e.toString());
  ///   }
  /// }
  /// ```
  ///
  /// **Validaciones del servidor:**
  /// - Mensaje no puede estar vacío
  /// - Longitud máxima: típicamente 1000-2000 caracteres
  /// - Solo puede enviar a órdenes propias
  ///
  /// **Comportamiento:**
  /// - El mensaje se guarda en la base de datos del servidor
  /// - El negocio recibirá notificación del nuevo mensaje
  /// - El mensaje aparece inmediatamente en el chat del usuario
  /// - El is_read inicial es false (no leído por el destinatario)
  ///
  /// **Importante:**
  /// - El texto se envía tal cual (no se sanitiza en el cliente)
  /// - El servidor debe sanitizar para prevenir XSS
  /// - No hay límite de velocidad de envío (implementar throttling si es necesario)
  /// - No hay confirmación de lectura por parte del negocio
  ///
  /// **Casos especiales:**
  /// - Mensaje vacío: el servidor rechazará la petición
  /// - Mensaje muy largo: error 413 (Payload Too Large)
  /// - Orden completada/cancelada: puede que el servidor lo permita o no
  ///
  /// **Optimización:**
  /// - Mostrar mensaje optimistamente en la UI antes de confirmación
  /// - Si falla el envío: remover de la lista y mostrar error
  /// - Implementar cola de retry para mensajes fallidos
  ///
  /// Excepciones lanzadas:
  /// - [Exception]: Con mensaje descriptivo del error
  ///   - 400: "El mensaje no puede estar vacío"
  ///   - 401: "No autenticado"
  ///   - 403: "No puedes enviar mensajes a esta orden"
  ///   - 404: "Orden no encontrada"
  ///   - 413: "Mensaje demasiado largo"
  ///   - 500: "Error del servidor al enviar mensaje"
  ///   - Timeout: "Tiempo de envío agotado"
  Future<ChatMessage> sendMessage(int orderId, String message) async {
    try {
      print('Enviando mensaje a orden $orderId...');
      print('Mensaje: $message');

      final response = await ApiService.dio.post(
        '/mobile/orders/$orderId/messages',
        data: {
          'message': message,
        },
      );

      print('Respuesta: ${response.data}');

      if (response.data['success'] == true) {
        final messageData = response.data['data'];
        final sentMessage = ChatMessage.fromJson(messageData);

        print('Mensaje enviado exitosamente');
        return sentMessage;
      } else {
        print('Error: ${response.data['message']}');
        throw Exception(response.data['message'] ?? 'Error al enviar mensaje');
      }
    } on DioException catch (e) {
      print('DioException al enviar: ${e.response?.data ?? e.message}');
      print('Status code: ${e.response?.statusCode}');
      throw Exception(_parseDioError(e));
    } catch (e) {
      print('Error inesperado al enviar: $e');
      rethrow;
    }
  }

  /// Marca todos los mensajes no leídos del chat como leídos.
  ///
  /// Actualiza el estado `is_read` de todos los mensajes del negocio
  /// que aún no han sido marcados como leídos por el usuario.
  ///
  /// Parámetros:
  /// - [orderId]: ID numérico de la orden
  ///
  /// Retorna:
  /// - Future<void>: Completa cuando la operación termina
  ///
  /// Endpoint:
  /// - PUT /mobile/orders/{orderId}/messages/mark-read
  ///
  /// Respuesta esperada del servidor:
  /// ```json
  /// {
  ///   "success": true,
  ///   "data": {
  ///     "messages_marked": 3
  ///   },
  ///   "message": "Mensajes marcados como leídos"
  /// }
  /// ```
  ///
  /// Uso típico:
  /// ```dart
  /// // Al abrir la pantalla de chat
  /// @override
  /// void initState() {
  ///   super.initState();
  ///   _loadMessages();
  ///
  ///   // Marcar mensajes como leídos después de cargarlos
  ///   Future.delayed(Duration(milliseconds: 500), () {
  ///     ChatService().markAsRead(widget.orderId);
  ///   });
  /// }
  ///
  /// // O al recibir notificación push y abrir chat
  /// void _handleNotification(Map<String, dynamic> data) {
  ///   if (data['type'] == 'new_message') {
  ///     final orderId = int.parse(data['order_id']);
  ///
  ///     Navigator.push(
  ///       context,
  ///       MaterialPageRoute(
  ///         builder: (_) => ChatScreen(orderId: orderId),
  ///       ),
  ///     );
  ///
  ///     // Marcar como leído al abrir
  ///     ChatService().markAsRead(orderId);
  ///   }
  /// }
  /// ```
  ///
  /// **Comportamiento:**
  /// - Solo marca como leídos los mensajes enviados por el NEGOCIO
  /// - Los mensajes del usuario ya están marcados como leídos
  /// - La operación es idempotente (se puede llamar múltiples veces sin efecto)
  /// - Si no hay mensajes no leídos: no hace nada (messages_marked = 0)
  ///
  /// **Importante:**
  /// - Esta operación NO lanza excepciones en caso de error
  /// - Los errores solo se registran en consola
  /// - Esto previene que fallos en "mark as read" bloqueen la UI
  /// - Es una operación "best effort" (se intenta pero no es crítica)
  ///
  /// **Integración con notificaciones:**
  /// - Al marcar como leído: el contador de mensajes no leídos se actualiza
  /// - Puede disparar actualización del badge de la app
  /// - El negocio NO recibe notificación de que leíste el mensaje
  ///
  /// **Cuándo llamar:**
  /// - Al abrir la pantalla de chat
  /// - Al recibir notificación push de nuevo mensaje y abrir el chat
  /// - Al hacer scroll hasta el final del chat (mensajes visibles)
  ///
  /// **Cuándo NO llamar:**
  /// - Al enviar mensaje (solo marca los tuyos como leídos automáticamente)
  /// - En background (cuando el usuario no está viendo el chat)
  /// - Repetidamente en un loop (solo una vez al abrir)
  ///
  /// **Optimización:**
  /// - Usar debounce si se llama frecuentemente
  /// - Verificar si hay mensajes no leídos antes de llamar
  /// - Cache local del estado de lectura para evitar llamadas innecesarias
  ///
  /// Excepciones:
  /// - NO lanza excepciones (manejo silencioso)
  /// - Errores se registran en consola para debugging
  /// - La operación siempre completa sin error
  Future<void> markAsRead(int orderId) async {
    try {
      print('Marcando mensajes como leídos para orden $orderId...');

      final response = await ApiService.dio.put(
        '/mobile/orders/$orderId/messages/mark-read',
      );

      if (response.data['success'] == true) {
        final markedCount = response.data['data']['messages_marked'];
        print('$markedCount mensajes marcados como leídos');
      }
    } on DioException catch (e) {
      print('Error marcando como leídos: ${e.message}');
      // No lanzar excepción, solo loguear
    }
  }

  /// Parsea errores de Dio a mensajes user-friendly.
  ///
  /// Convierte excepciones técnicas de Dio en mensajes descriptivos
  /// en español que puedan mostrarse al usuario final.
  ///
  /// Parámetros:
  /// - [e]: Excepción de tipo DioException
  ///
  /// Retorna:
  /// - [String]: Mensaje de error descriptivo en español
  ///
  /// Uso interno:
  /// - Llamado por [getMessages] y [sendMessage] al capturar DioException
  /// - NO debe llamarse directamente desde fuera de la clase
  ///
  /// **Procesamiento de errores:**
  ///
  /// 1. **Respuesta con datos (response.data != null):**
  ///    - Si es Map: extrae campo 'message'
  ///    - Si no tiene 'message': retorna "Error en la petición"
  ///    - Si no es Map: convierte a String
  ///
  /// 2. **Sin respuesta (timeout, sin conexión, etc.):**
  ///    - connectionTimeout: "Tiempo de conexión agotado"
  ///    - sendTimeout: "Tiempo de envío agotado"
  ///    - receiveTimeout: "Tiempo de recepción agotado"
  ///    - badResponse: "Respuesta inválida del servidor"
  ///    - cancel: "Petición cancelada"
  ///    - Otros: e.message o "Error de conexión"
  ///
  /// Ejemplos de mensajes retornados:
  /// ```dart
  /// // Errores del servidor (con response.data)
  /// "La orden no fue encontrada"
  /// "No tienes permiso para ver estos mensajes"
  /// "El mensaje no puede estar vacío"
  ///
  /// // Errores de red
  /// "Tiempo de conexión agotado"
  /// "Error de conexión"
  /// "Respuesta inválida del servidor"
  /// ```
  ///
  /// **Importante:**
  /// - Los mensajes están en español para usuarios finales
  /// - Se registra el error completo en consola para debugging
  /// - Los errores HTTP 4xx/5xx se extraen del response.data['message']
  /// - Los errores de red se traducen según el tipo de DioException
  String _parseDioError(DioException e) {
    if (e.response?.data != null) {
      if (e.response!.data is Map) {
        return e.response!.data['message'] ?? 'Error en la petición';
      }
      return e.response!.data.toString();
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return 'Tiempo de conexión agotado';
      case DioExceptionType.sendTimeout:
        return 'Tiempo de envío agotado';
      case DioExceptionType.receiveTimeout:
        return 'Tiempo de recepción agotado';
      case DioExceptionType.badResponse:
        return 'Respuesta inválida del servidor';
      case DioExceptionType.cancel:
        return 'Petición cancelada';
      default:
        return e.message ?? 'Error de conexión';
    }
  }
}
