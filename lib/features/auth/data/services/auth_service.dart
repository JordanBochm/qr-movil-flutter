/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: auth_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de autenticación
 * - ID: 2 | Modified on: 16/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Corrección de null-safety y mejoras en manejo de errores
 */

import 'dart:io' show Platform;
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../../../core/config/api_config.dart';
import '../models/auth_user.dart';
import '../models/auth_response.dart';
import 'secure_storage_service.dart';
import '../../../../core/connection/api_service.dart';

/// Servicio de autenticación centralizado para la aplicación Order QR Mobile.
///
/// Gestiona todas las operaciones relacionadas con autenticación de usuarios,
/// incluyendo registro, login tradicional, autenticación con Google,
/// gestión de tokens JWT, cambio de dispositivo y persistencia de sesión.
///
/// **Integración con:**
/// - Firebase Authentication para Google Sign-In
/// - Backend Laravel para autenticación email/password
/// - Secure Storage para persistencia segura de tokens
/// - FCM (Firebase Cloud Messaging) para notificaciones push
///
/// **Flujos soportados:**
/// - Registro con email/password
/// - Login con email/password
/// - Login con Google (OAuth 2.0)
/// - Cambio de dispositivo autorizado
/// - Verificación de sesión persistente
/// - Logout completo (local + servidor)
class AuthService {
  /// Cliente HTTP Dio configurado con URL base y timeouts del backend Laravel.
  ///
  /// Incluye configuración de headers por defecto y timeouts
  /// definidos en [ApiConfig] para todas las peticiones HTTP.
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.BASE_URL,
      connectTimeout: ApiConfig.CONNECTION_TIMEOUT,
      receiveTimeout: ApiConfig.RECEIVE_TIMEOUT,
      headers: ApiConfig.HEADERS,
    ),
  );

  /// Cliente de Google Sign-In configurado con scopes y credenciales OAuth.
  ///
  /// Configurado con:
  /// - Scopes: email, profile
  /// - Server Client ID para autenticación backend
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    // Web Client ID de Google Cloud Console (client_type: 3)
    serverClientId: '473319249019-qcf7ichcssu7p1m0ckbtu954eoop57ss.apps.googleusercontent.com',
  );

  /// Instancia de Firebase Authentication para gestión de usuarios OAuth.
  static final firebase_auth.FirebaseAuth _firebaseAuth = firebase_auth.FirebaseAuth.instance;

  /// Servicio de almacenamiento seguro para persistencia de tokens y datos de usuario.
  final SecureStorageService _storage = SecureStorageService();

  /// Configura el token JWT de autorización en los headers de todas las peticiones HTTP.
  ///
  /// Este método debe llamarse tras un login exitoso para que todas
  /// las peticiones subsecuentes incluyan el header `Authorization: Bearer {token}`.
  ///
  /// Parámetros:
  /// - [token]: Token JWT obtenido tras autenticación exitosa
  static void setToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }

  /// Remueve el token JWT de autorización de los headers HTTP.
  ///
  /// Debe llamarse al cerrar sesión para prevenir peticiones
  /// no autorizadas con credenciales obsoletas.
  static void removeToken() {
    _dio.options.headers.remove('Authorization');
  }

  /// Registra un nuevo usuario en el sistema con email y contraseña.
  ///
  /// Crea una nueva cuenta de usuario en el backend Laravel, opcionalmente
  /// vinculándola a un dispositivo específico y registrando el token FCM
  /// para notificaciones push.
  ///
  /// Parámetros:
  /// - [email]: Correo electrónico institucional del usuario
  /// - [password]: Contraseña (mínimo 6 caracteres según validación backend)
  /// - [name]: Nombre completo del usuario
  /// - [deviceId]: Identificador único del dispositivo (opcional)
  /// - [fcmToken]: Token FCM para notificaciones push (opcional, se obtiene automáticamente)
  ///
  /// Retorna:
  /// - [AuthResponse]: Objeto con resultado de la operación, token JWT y datos del usuario
  ///
  /// Comportamiento:
  /// 1. Obtiene token FCM si no se proporciona
  /// 2. Envía petición de registro al backend
  /// 3. Si es exitoso, guarda token en Secure Storage
  /// 4. Obtiene datos completos del usuario del servidor
  /// 5. Persiste usuario en storage local
  ///
  /// Excepciones manejadas:
  /// - [DioException]: Errores de red, timeouts, respuestas 4xx/5xx
  /// - Status 422: Errores de validación (retorna mensaje específico)
  /// - Status 409: Email ya registrado
  /// - Otras excepciones: Error genérico con mensaje descriptivo
  Future<AuthResponse> register({
    required String email,
    required String password,
    required String name,
    String? deviceId,
    String? fcmToken,
  }) async {
    try {
      // Obtener FCM token si no se proporcionó
      final token = fcmToken ?? await FirebaseMessaging.instance.getToken();

      final data = {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password, // Laravel requiere confirmación
      };

      // Solo agregar device_id si se proporciona
      if (deviceId != null && deviceId.isNotEmpty) {
        data['device_id'] = deviceId;
      }

      // Agregar FCM token y platform
      if (token != null) {
        data['fcm_token'] = token;
        data['platform'] = Platform.isIOS ? 'ios' : 'android';
        print('[FCM] Enviando token en registro: ${token.substring(0, 20)}...');
      }

      final response = await _dio.post(
        ApiConfig.AUTH_REGISTER,
        data: data,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final authResponse = AuthResponse.fromJson(response.data);

        if (authResponse.success && authResponse.token != null) {
          print('Guardando token en storage (Registro): ${authResponse.token!.substring(0, 10)}...');
          await _storage.saveToken(authResponse.token!);
          setToken(authResponse.token!);

          // Si el backend no devuelve el usuario, obtenerlo del servidor
          AuthUser? user = authResponse.user;
          if (user == null) {
            print('Usuario no incluido en respuesta Registro, obteniendo del servidor...');
            user = await getCurrentUser();
          }

          if (user != null) {
            print('Guardando usuario en storage (Registro): ${user.email}');
            await _storage.saveUser(user);
            print('Registro completado exitosamente');

            // Actualizar la respuesta con el usuario obtenido
            return AuthResponse(
              success: true,
              message: authResponse.message,
              token: authResponse.token,
              user: user,
            );
          }
        }

        return authResponse;
      }

      return AuthResponse(
        success: false,
        message: 'Error al crear la cuenta',
      );
    } on DioException catch (e) {
      print('Error DioException en registro: ${e.response?.data}');

      if (e.response?.statusCode == 422) {
        final data = e.response?.data;
        if (data != null && data['errors'] != null) {
          // Errores de validación
          final errors = data['errors'] as Map<String, dynamic>;
          final firstError = errors.values.first;
          return AuthResponse(
            success: false,
            message: firstError is List ? firstError[0] : firstError.toString(),
          );
        }
      }

      if (e.response?.statusCode == 409) {
        return AuthResponse(
          success: false,
          message: 'El correo electrónico ya está registrado',
        );
      }

      return AuthResponse(
        success: false,
        message: e.response?.data['message'] ?? 'Error de conexión',
      );
    } catch (e) {
      print('Error general en registro: $e');
      return AuthResponse(
        success: false,
        message: 'Error al crear la cuenta: ${e.toString()}',
      );
    }
  }

  /// Autentica un usuario existente con email y contraseña.
  ///
  /// Valida las credenciales contra el backend Laravel y obtiene
  /// un token JWT para peticiones autenticadas subsecuentes.
  ///
  /// Parámetros:
  /// - [email]: Correo electrónico del usuario
  /// - [password]: Contraseña del usuario
  /// - [deviceId]: Identificador del dispositivo (opcional)
  /// - [fcmToken]: Token FCM para notificaciones (opcional, se obtiene automáticamente)
  ///
  /// Retorna:
  /// - [AuthResponse]: Objeto con resultado, token JWT y datos del usuario
  ///   - Si `requiresDeviceChange` es true, el usuario debe autorizar cambio de dispositivo
  ///
  /// Comportamiento:
  /// 1. Obtiene token FCM si no se proporciona
  /// 2. Envía credenciales al backend
  /// 3. Si es exitoso, guarda token en Secure Storage
  /// 4. Configura token en headers HTTP
  /// 5. Obtiene y persiste datos completos del usuario
  ///
  /// Excepciones manejadas:
  /// - Status 401: Credenciales incorrectas
  /// - Status 403: Requiere cambio de dispositivo (retorna flag especial)
  /// - [DioException]: Otros errores de red
  Future<AuthResponse> login({
    required String email,
    required String password,
    String? deviceId,
    String? fcmToken,
  }) async {
    try {
      // Obtener FCM token si no se proporcionó
      final token = fcmToken ?? await FirebaseMessaging.instance.getToken();

      final data = {
        'email': email,
        'password': password,
      };

      // Solo agregar device_id si se proporciona
      if (deviceId != null && deviceId.isNotEmpty) {
        data['device_id'] = deviceId;
      }

      // Agregar FCM token y platform
      if (token != null) {
        data['fcm_token'] = token;
        data['platform'] = Platform.isIOS ? 'ios' : 'android';
        print('[FCM] Enviando token en login: ${token.substring(0, 20)}...');
      }

      final response = await _dio.post(
        ApiConfig.AUTH_LOGIN,
        data: data,
      );

      if (response.statusCode == 200) {
        final authResponse = AuthResponse.fromJson(response.data);

        if (authResponse.success && authResponse.token != null) {
          print('Guardando token en storage (Email): ${authResponse.token!.substring(0, 10)}...');
          await _storage.saveToken(authResponse.token!);
          setToken(authResponse.token!);

          // Si el backend no devuelve el usuario, obtenerlo del servidor
          AuthUser? user = authResponse.user;
          if (user == null) {
            print('Usuario no incluido en respuesta Email, obteniendo del servidor...');
            user = await getCurrentUser();
          }

          if (user != null) {
            print('Guardando usuario en storage (Email): ${user.email}');
            await _storage.saveUser(user);
            print('Sesión de Email guardada exitosamente');

            // Actualizar la respuesta con el usuario obtenido
            return AuthResponse(
              success: true,
              message: authResponse.message,
              token: authResponse.token,
              user: user,
            );
          }
        }

        return authResponse;
      }

      return AuthResponse(
        success: false,
        message: 'Error al iniciar sesión',
      );
    } on DioException catch (e) {
      print('Error DioException en login: ${e.response?.data}');

      if (e.response?.statusCode == 401) {
        return AuthResponse(
          success: false,
          message: 'Credenciales incorrectas',
        );
      }

      if (e.response?.statusCode == 403) {
        final data = e.response?.data;
        if (data != null && data['requires_device_change'] == true) {
          return AuthResponse(
            success: false,
            message: data['message'] ?? 'Dispositivo diferente detectado',
            requiresDeviceChange: true,
          );
        }
      }

      return AuthResponse(
        success: false,
        message: e.response?.data['message'] ?? 'Error de conexión',
      );
    } catch (e) {
      print('Error general en login: $e');
      return AuthResponse(
        success: false,
        message: 'Error al iniciar sesión: ${e.toString()}',
      );
    }
  }

  /// Autentica un usuario mediante Google Sign-In (OAuth 2.0).
  ///
  /// Flujo completo de autenticación con Google:
  /// 1. Abre diálogo de Google Sign-In nativo
  /// 2. Usuario selecciona cuenta de Google
  /// 3. Obtiene tokens de Google (idToken, accessToken)
  /// 4. Autentica con Firebase usando credenciales de Google
  /// 5. Envía ID token al backend Laravel para validación
  /// 6. Backend crea/actualiza usuario y retorna JWT
  ///
  /// Parámetros:
  /// - [deviceId]: Identificador único del dispositivo para vinculación
  ///
  /// Retorna:
  /// - [AuthResponse]: Resultado con token JWT y datos del usuario
  ///
  /// Comportamiento en caso de error:
  /// - Cierra automáticamente sesión de Google y Firebase
  /// - Retorna mensaje descriptivo del error
  ///
  /// Excepciones manejadas:
  /// - Usuario cancela el login (retorna mensaje informativo)
  /// - Error en autenticación Firebase
  /// - Error en backend Laravel
  /// - [DioException]: Errores de red
  Future<AuthResponse> loginWithGoogle(String deviceId) async {
    try {
      // 1. Google Sign-In
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        return AuthResponse(
          success: false,
          message: 'Inicio de sesión cancelado',
        );
      }

      // 2. Obtener autenticación de Google
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 3. Crear credenciales de Firebase (opcional, para verificación)
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Sign in con Firebase
      final firebase_auth.UserCredential userCredential = await _firebaseAuth.signInWithCredential(credential);

      final firebase_auth.User? firebaseUser = userCredential.user;

      if (firebaseUser == null) {
        throw Exception('No se pudo autenticar con Firebase');
      }

      // 5. Enviar al backend
      final response = await _dio.post(
        ApiConfig.AUTH_LOGIN_GOOGLE,
        data: {
          'google_id': firebaseUser.uid,
          'email': firebaseUser.email,
          'name': firebaseUser.displayName ?? 'Usuario',
          'profile_photo_url': firebaseUser.photoURL,
          'device_id': deviceId,
          'id_token': googleAuth.idToken,
        },
      );

      if (response.statusCode == 200) {
        final authResponse = AuthResponse.fromJson(response.data);

        if (authResponse.success && authResponse.token != null) {
          print('Guardando token en storage (Google): ${authResponse.token!.substring(0, 10)}...');
          await _storage.saveToken(authResponse.token!);
          setToken(authResponse.token!);

          // Si el backend no devuelve el usuario, obtenerlo del servidor
          AuthUser? user = authResponse.user;
          if (user == null) {
            print('Usuario no incluido en respuesta Google, obteniendo del servidor...');
            user = await getCurrentUser();
          }

          if (user != null) {
            print('Guardando usuario en storage (Google): ${user.email}');
            await _storage.saveUser(user);
            print('Sesión de Google guardada exitosamente');

            // Actualizar la respuesta con el usuario obtenido
            return AuthResponse(
              success: true,
              message: authResponse.message,
              token: authResponse.token,
              user: user,
            );
          } else {
            print('No se pudo obtener el usuario del servidor (Google)');
          }
        }

        return authResponse;
      }

      throw Exception(response.data['message'] ?? 'Error en el login con Google');
    } on DioException catch (e) {
      // Cerrar sesión de Google si falla
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();

      return AuthResponse(
        success: false,
        message: _handleError(e),
      );
    } catch (e) {
      // Cerrar sesión de Google si falla
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();

      return AuthResponse(
        success: false,
        message: 'Error con Google Sign-In: ${e.toString()}',
      );
    }
  }

  // MÉTODOS DE VERIFICACIÓN DE EMAIL DESHABILITADOS
  // Google Sign-In no requiere verificación de email

  /*
  /// Verificar email (DESHABILITADO)
  Future<AuthResponse> verifyEmail(int userId, String code) async {
    return AuthResponse(
      success: false,
      message: 'Verificación de email no necesaria con Google Sign-In.',
    );
  }

  /// Reenviar código de verificación (DESHABILITADO)
  Future<AuthResponse> resendVerificationCode(int userId) async {
    return AuthResponse(
      success: false,
      message: 'Verificación de email no necesaria con Google Sign-In.',
    );
  }
  */

  /// Solicita autorización para cambiar de dispositivo vinculado.
  ///
  /// Cuando un usuario intenta iniciar sesión desde un dispositivo diferente
  /// al registrado, debe solicitar un cambio autorizado. Este método envía
  /// un código de verificación al email del usuario.
  ///
  /// Parámetros:
  /// - [userId]: ID del usuario que solicita el cambio
  /// - [newDeviceId]: Identificador del nuevo dispositivo
  ///
  /// Retorna:
  /// - [AuthResponse]: Resultado de la solicitud con mensaje informativo
  ///
  /// Excepciones manejadas:
  /// - [DioException]: Errores de red o servidor
  Future<AuthResponse> requestDeviceChange({
    required int userId,
    required String newDeviceId,
  }) async {
    try {
      final response = await _dio.post(
        ApiConfig.DEVICE_CHANGE_REQUEST,
        data: {
          'user_id': userId,
          'new_device_id': newDeviceId,
        },
      );

      return AuthResponse.fromJson(response.data);
    } on DioException catch (e) {
      return AuthResponse(
        success: false,
        message: _handleError(e),
      );
    }
  }

  /// Verifica y autoriza el cambio de dispositivo con código recibido por email.
  ///
  /// Completa el proceso de cambio de dispositivo validando el código
  /// enviado al email del usuario y su contraseña actual.
  ///
  /// Parámetros:
  /// - [requestId]: ID de la solicitud de cambio generada previamente
  /// - [code]: Código de verificación recibido por email
  /// - [password]: Contraseña actual del usuario para confirmar identidad
  ///
  /// Retorna:
  /// - [AuthResponse]: Resultado con nuevo token JWT si es exitoso
  ///
  /// Comportamiento exitoso:
  /// - Guarda el nuevo token en Secure Storage
  /// - Actualiza datos del usuario en storage local
  /// - Configura token en headers HTTP
  ///
  /// Excepciones manejadas:
  /// - Código inválido o expirado
  /// - Contraseña incorrecta
  /// - [DioException]: Errores de red
  Future<AuthResponse> verifyDeviceChange({
    required int requestId,
    required String code,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        ApiConfig.DEVICE_VERIFY_CHANGE,
        data: {
          'request_id': requestId,
          'code': code,
          'password': password,
        },
      );

      if (response.statusCode == 200) {
        final authResponse = AuthResponse.fromJson(response.data);

        if (authResponse.success && authResponse.token != null && authResponse.user != null) {
          await _storage.saveToken(authResponse.token!);
          await _storage.saveUser(authResponse.user!);
          setToken(authResponse.token!);
        }

        return authResponse;
      }

      throw Exception(response.data['message'] ?? 'Error al verificar cambio');
    } on DioException catch (e) {
      return AuthResponse(
        success: false,
        message: _handleError(e),
      );
    }
  }

  /// Obtiene los datos completos del usuario actualmente autenticado desde el servidor.
  ///
  /// Consulta el endpoint `/auth/me` del backend para obtener los datos
  /// actualizados del usuario. Requiere un token JWT válido.
  ///
  /// Retorna:
  /// - [AuthUser]: Datos completos del usuario si está autenticado
  /// - `null`: Si no hay token o el token es inválido
  ///
  /// Comportamiento:
  /// 1. Recupera token JWT del Secure Storage
  /// 2. Configura token en headers HTTP (tanto en este servicio como en ApiService)
  /// 3. Consulta datos del usuario al backend
  /// 4. Persiste datos actualizados en storage local
  ///
  /// Uso típico:
  /// - Verificar sesión al iniciar app
  /// - Refrescar datos del usuario
  /// - Validar token almacenado
  Future<AuthUser?> getCurrentUser() async {
    try {
      final token = await _storage.getToken();
      if (token == null) return null;

      setToken(token);
      // IMPORTANTE: También configurar en ApiService para las peticiones de órdenes
      ApiService.setAuthToken(token);

      final response = await _dio.get(ApiConfig.AUTH_ME);

      if (response.statusCode == 200 && response.data['success'] == true) {
        final user = AuthUser.fromJson(response.data['data']);
        await _storage.saveUser(user);
        return user;
      }

      return null;
    } catch (e) {
      print('Error al obtener usuario actual: $e');
      return null;
    }
  }

  /// Verifica si existe una sesión de usuario activa y válida.
  ///
  /// Comprueba la existencia de un token JWT en storage y valida
  /// que sea aceptado por el servidor consultando los datos del usuario.
  ///
  /// Retorna:
  /// - `true`: Si hay token válido y el servidor lo acepta
  /// - `false`: Si no hay token, es inválido o el servidor lo rechaza
  ///
  /// Uso típico:
  /// - Decidir si mostrar pantalla de login o home al iniciar app
  /// - Verificar sesión antes de operaciones sensibles
  Future<bool> isAuthenticated() async {
    final token = await _storage.getToken();
    if (token == null) return false;

    try {
      setToken(token);
      final user = await getCurrentUser();
      return user != null;
    } catch (e) {
      return false;
    }
  }

  /// Cierra la sesión del usuario local y remotamente.
  ///
  /// Realiza un logout completo:
  /// 1. Notifica al backend para invalidar el token JWT
  /// 2. Limpia todos los datos de autenticación del Secure Storage
  /// 3. Remueve token de los headers HTTP
  /// 4. Cierra sesión de Google/Firebase si está activa
  ///
  /// **Importante:** Este método SIEMPRE limpia los datos locales,
  /// incluso si falla la comunicación con el servidor, garantizando
  /// que el usuario quede desautenticado en el dispositivo.
  ///
  /// Excepciones manejadas:
  /// - Errores de red al notificar al servidor (se ignoran)
  /// - Errores al cerrar sesión de Google (se registran en console)
  Future<void> logout() async {
    try {
      // Intentar cerrar sesión en el servidor
      final token = await _storage.getToken();
      if (token != null) {
        setToken(token);
        await _dio.post(ApiConfig.AUTH_LOGOUT);
      }
    } catch (e) {
      print('Error al cerrar sesión en el servidor: $e');
    } finally {
      // Limpiar datos locales
      await _storage.clearAuthData();
      removeToken();

      // Cerrar sesión de Google si existe
      try {
        if (await _googleSignIn.isSignedIn()) {
          await _googleSignIn.signOut();
        }
        await _firebaseAuth.signOut();
      } catch (e) {
        print('Error al cerrar sesión de Google: $e');
      }
    }
  }

  // MÉTODOS DE CONTRASEÑA DESHABILITADOS
  // Google Sign-In gestiona las contraseñas de forma externa

  /*
  /// Cambiar contraseña (DESHABILITADO)
  Future<AuthResponse> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return AuthResponse(
      success: false,
      message: 'Gestión de contraseñas no disponible. Google maneja tu seguridad.',
    );
  }

  /// Recuperar contraseña (DESHABILITADO)
  Future<AuthResponse> forgotPassword(String email) async {
    return AuthResponse(
      success: false,
      message: 'Recuperación de contraseña no disponible. Usa Google Sign-In.',
    );
  }

  /// Resetear contraseña (DESHABILITADO)
  Future<AuthResponse> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    return AuthResponse(
      success: false,
      message: 'Reseteo de contraseña no disponible. Usa Google Sign-In.',
    );
  }
  */

  /// Maneja errores de Dio y los convierte en mensajes legibles para el usuario.
  ///
  /// Traduce los diferentes tipos de [DioException] y códigos de status HTTP
  /// a mensajes descriptivos en español que pueden mostrarse en la UI.
  ///
  /// Parámetros:
  /// - [e]: Excepción de Dio a procesar
  ///
  /// Retorna:
  /// - Mensaje de error en español legible para el usuario
  ///
  /// Tipos de error manejados:
  /// - Timeouts (conexión, envío, recepción)
  /// - Respuestas HTTP 4xx/5xx con mensajes específicos
  /// - Petición cancelada
  /// - Sin conexión a internet
  String _handleError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Tiempo de espera agotado';

      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final data = e.response?.data;

        if (data != null && data['message'] != null) {
          return data['message'];
        }

        switch (statusCode) {
          case 401:
            return 'Credenciales inválidas';
          case 403:
            return 'Acceso denegado';
          case 404:
            return 'Recurso no encontrado';
          case 422:
            return 'Datos inválidos';
          case 429:
            return 'Demasiados intentos, intenta más tarde';
          case 500:
            return 'Error del servidor';
          default:
            return 'Error: $statusCode';
        }

      case DioExceptionType.cancel:
        return 'Petición cancelada';

      case DioExceptionType.unknown:
        return 'Sin conexión a internet';

      default:
        return 'Error desconocido';
    }
  }
}
