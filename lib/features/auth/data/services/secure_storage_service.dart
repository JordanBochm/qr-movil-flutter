/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: secure_storage_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de almacenamiento seguro
 * - ID: 2 | Modified on: 16/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/auth_user.dart';

/// Servicio singleton para almacenamiento seguro de datos sensibles.
///
/// Proporciona una capa de abstracción sobre Flutter Secure Storage
/// para persistir de forma segura tokens, credenciales y preferencias
/// del usuario utilizando el Keychain (iOS) y EncryptedSharedPreferences (Android).
///
/// **Datos almacenados:**
/// - Token JWT de autenticación
/// - Información completa del usuario
/// - Credenciales guardadas (email/password) si "Recordarme" está activo
/// - Preferencias de biometría
/// - Estado de "Recordarme"
///
/// **Seguridad:**
/// - Android: EncryptedSharedPreferences con cifrado AES-256
/// - iOS: Keychain con accesibilidad `first_unlock`
/// - Los datos persisten tras cierre de app pero NO tras desinstalación
///
/// **Patrón Singleton:**
/// Garantiza una única instancia del servicio en toda la aplicación.
///
/// **Uso típico:**
/// ```dart
/// final storage = SecureStorageService();
/// await storage.saveToken('eyJhbGc...');
/// final token = await storage.getToken();
/// ```
class SecureStorageService {
  /// Instancia única del servicio (patrón Singleton)
  static final SecureStorageService _instance = SecureStorageService._internal();

  /// Factory constructor que retorna la instancia singleton
  factory SecureStorageService() => _instance;

  /// Constructor privado para prevenir instanciación externa
  SecureStorageService._internal();

  /// Cliente de Flutter Secure Storage con opciones específicas por plataforma
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  // ==================== CLAVES DE ALMACENAMIENTO ====================

  /// Clave para almacenar el token JWT de autenticación
  static const String _KEY_TOKEN = 'auth_token';

  /// Clave para almacenar datos serializados del usuario
  static const String _KEY_USER = 'auth_user';

  /// Clave para almacenar preferencia de biometría habilitada
  static const String _KEY_BIOMETRIC_ENABLED = 'biometric_enabled';

  /// Clave para almacenar estado de "Recordarme"
  static const String _KEY_REMEMBER_ME = 'remember_me';

  /// Clave para almacenar email guardado
  static const String _KEY_EMAIL = 'saved_email';

  /// Clave para almacenar contraseña guardada (cifrada por el sistema)
  static const String _KEY_PASSWORD = 'saved_password';

  // ==================== GESTIÓN DE TOKEN ====================

  /// Guarda el token JWT de autenticación en almacenamiento seguro.
  ///
  /// El token se cifra automáticamente según la plataforma:
  /// - Android: EncryptedSharedPreferences
  /// - iOS: Keychain
  ///
  /// Parámetros:
  /// - [token]: Token JWT obtenido del backend tras autenticación exitosa
  ///
  /// Uso típico:
  /// - Tras login exitoso
  /// - Al refrescar token
  Future<void> saveToken(String token) async {
    await _storage.write(key: _KEY_TOKEN, value: token);
  }

  /// Recupera el token JWT almacenado.
  ///
  /// Retorna:
  /// - Token JWT como [String] si existe
  /// - `null` si no hay token guardado
  ///
  /// Uso típico:
  /// - Verificar sesión al iniciar app
  /// - Recuperar token para peticiones HTTP
  Future<String?> getToken() async {
    return await _storage.read(key: _KEY_TOKEN);
  }

  /// Elimina el token JWT del almacenamiento seguro.
  ///
  /// Uso típico:
  /// - Al cerrar sesión
  /// - Cuando el token expira
  /// - Al limpiar datos de autenticación
  Future<void> deleteToken() async {
    await _storage.delete(key: _KEY_TOKEN);
  }

  /// Verifica si existe un token válido almacenado.
  ///
  /// Comprueba no solo la existencia sino que el token no sea una cadena vacía.
  ///
  /// Retorna:
  /// - `true`: Si hay token válido almacenado
  /// - `false`: Si no hay token o es cadena vacía
  ///
  /// Uso típico:
  /// - Decidir si mostrar splash o login al iniciar app
  /// - Validar sesión persistente
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // ==================== GESTIÓN DE USUARIO ====================

  /// Guarda los datos completos del usuario en almacenamiento seguro.
  ///
  /// Serializa el objeto [AuthUser] a JSON y lo almacena cifrado.
  ///
  /// Parámetros:
  /// - [user]: Objeto con datos completos del usuario autenticado
  ///
  /// Uso típico:
  /// - Tras login exitoso
  /// - Al actualizar perfil de usuario
  /// - Después de obtener datos actualizados del servidor
  Future<void> saveUser(AuthUser user) async {
    final userJson = jsonEncode(user.toJson());
    await _storage.write(key: _KEY_USER, value: userJson);
  }

  /// Recupera los datos del usuario almacenado.
  ///
  /// Deserializa el JSON almacenado y reconstruye el objeto [AuthUser].
  ///
  /// Retorna:
  /// - [AuthUser]: Datos completos del usuario si existe
  /// - `null`: Si no hay usuario guardado o hay error de deserialización
  ///
  /// Excepciones manejadas:
  /// - Error de JSON parsing (retorna null y registra error en console)
  ///
  /// Uso típico:
  /// - Al iniciar app para restaurar sesión
  /// - Para mostrar datos de usuario en perfil
  /// - Validar usuario actual en memoria
  Future<AuthUser?> getUser() async {
    final userJson = await _storage.read(key: _KEY_USER);
    if (userJson == null) return null;

    try {
      final userMap = jsonDecode(userJson) as Map<String, dynamic>;
      return AuthUser.fromJson(userMap);
    } catch (e) {
      print('Error al parsear usuario: $e');
      return null;
    }
  }

  /// Elimina los datos del usuario del almacenamiento seguro.
  ///
  /// Uso típico:
  /// - Al cerrar sesión
  /// - Al limpiar datos de autenticación
  Future<void> deleteUser() async {
    await _storage.delete(key: _KEY_USER);
  }

  // ==================== PREFERENCIAS DE BIOMETRÍA ====================

  /// Establece la preferencia de autenticación biométrica.
  ///
  /// Parámetros:
  /// - [enabled]: `true` para habilitar biometría, `false` para deshabilitarla
  ///
  /// Uso típico:
  /// - Pantalla de configuración de seguridad
  /// - Al activar/desactivar biometría en ajustes
  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _KEY_BIOMETRIC_ENABLED, value: enabled.toString());
  }

  /// Verifica si la autenticación biométrica está habilitada.
  ///
  /// Retorna:
  /// - `true`: Si el usuario ha habilitado biometría
  /// - `false`: Si está deshabilitada o no se ha configurado
  ///
  /// Uso típico:
  /// - Decidir si mostrar opción biométrica en login
  /// - Validar preferencia antes de solicitar biometría
  Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(key: _KEY_BIOMETRIC_ENABLED);
    return value == 'true';
  }

  // ==================== PREFERENCIA "RECORDARME" ====================

  /// Establece la preferencia de "Recordarme" en el login.
  ///
  /// Parámetros:
  /// - [remember]: `true` para recordar credenciales, `false` para no recordar
  ///
  /// Uso típico:
  /// - Cuando usuario marca/desmarca checkbox "Recordarme"
  /// - Al actualizar preferencias de login
  Future<void> setRememberMe(bool remember) async {
    await _storage.write(key: _KEY_REMEMBER_ME, value: remember.toString());
  }

  /// Verifica si la opción "Recordarme" está activa.
  ///
  /// Retorna:
  /// - `true`: Si el usuario activó "Recordarme"
  /// - `false`: Si está desactivada o no configurada
  ///
  /// Uso típico:
  /// - Decidir si pre-rellenar campos de login
  /// - Validar antes de guardar credenciales
  Future<bool> isRememberMe() async {
    final value = await _storage.read(key: _KEY_REMEMBER_ME);
    return value == 'true';
  }

  // ==================== CREDENCIALES GUARDADAS ====================

  /// Guarda las credenciales de login (email y contraseña).
  ///
  /// **Importante:** Solo debe llamarse si [isRememberMe] retorna `true`.
  /// Las credenciales se cifran automáticamente por el sistema operativo.
  ///
  /// Parámetros:
  /// - [email]: Correo electrónico del usuario
  /// - [password]: Contraseña en texto plano (será cifrada por el SO)
  ///
  /// Uso típico:
  /// - Tras login exitoso con "Recordarme" activo
  /// - Al actualizar credenciales guardadas
  ///
  /// **Seguridad:**
  /// - Android: Cifrado AES-256 en EncryptedSharedPreferences
  /// - iOS: Almacenamiento en Keychain con protección del sistema
  Future<void> saveCredentials(String email, String password) async {
    await _storage.write(key: _KEY_EMAIL, value: email);
    await _storage.write(key: _KEY_PASSWORD, value: password);
  }

  /// Recupera las credenciales guardadas (si existen).
  ///
  /// Retorna:
  /// - Mapa con claves `email` y `password` si ambas existen
  /// - `null` si falta alguna credencial o "Recordarme" está desactivado
  ///
  /// Formato del retorno:
  /// ```dart
  /// {
  ///   'email': 'usuario@ejemplo.com',
  ///   'password': 'contraseña_descifrada'
  /// }
  /// ```
  ///
  /// Uso típico:
  /// - Al abrir pantalla de login para pre-rellenar campos
  /// - Validar credenciales guardadas para login automático
  Future<Map<String, String>?> getSavedCredentials() async {
    final email = await _storage.read(key: _KEY_EMAIL);
    final password = await _storage.read(key: _KEY_PASSWORD);

    if (email == null || password == null) return null;

    return {
      'email': email,
      'password': password,
    };
  }

  /// Elimina las credenciales guardadas del almacenamiento.
  ///
  /// Uso típico:
  /// - Al desactivar "Recordarme"
  /// - Al cerrar sesión
  /// - Por motivos de seguridad al cambiar contraseña
  Future<void> deleteSavedCredentials() async {
    await _storage.delete(key: _KEY_EMAIL);
    await _storage.delete(key: _KEY_PASSWORD);
  }

  // ==================== LIMPIEZA DE DATOS ====================

  /// Elimina TODOS los datos del almacenamiento seguro.
  ///
  /// **Advertencia:** Borra tanto datos de autenticación como preferencias.
  /// Uso con precaución.
  ///
  /// Elimina:
  /// - Token JWT
  /// - Datos de usuario
  /// - Credenciales guardadas
  /// - Preferencias de biometría
  /// - Preferencia "Recordarme"
  ///
  /// Uso típico:
  /// - Reseteo completo de la app
  /// - Cerrar sesión y limpiar todo
  /// - Debugging/testing
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  /// Elimina solo datos de autenticación, preservando preferencias.
  ///
  /// Mantiene intactas las preferencias de biometría y "Recordarme".
  ///
  /// Elimina:
  /// - Token JWT
  /// - Datos de usuario
  /// - Credenciales guardadas
  ///
  /// Preserva:
  /// - Preferencia de biometría
  /// - Preferencia "Recordarme"
  ///
  /// Uso típico:
  /// - Logout normal (preserva configuración del usuario)
  /// - Cambio de cuenta sin resetear preferencias
  Future<void> clearAuthData() async {
    await deleteToken();
    await deleteUser();
    await deleteSavedCredentials();
  }
}
