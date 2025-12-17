/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: biometric_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de autenticación biométrica
 * - ID: 2 | Modified on: 16/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:flutter/services.dart';

/// Servicio singleton para gestión de autenticación biométrica.
///
/// Proporciona una interfaz unificada para interactuar con sensores
/// biométricos del dispositivo (huella digital, Face ID, iris, etc.)
/// utilizando el plugin `local_auth`.
///
/// **Características:**
/// - Detección automática de sensores disponibles
/// - Validación de disponibilidad de biometría
/// - Autenticación con mensajes personalizables
/// - Manejo robusto de errores específicos de biometría
/// - Patrón Singleton para gestión centralizada
///
/// **Tipos de biometría soportados:**
/// - Huella digital (fingerprint)
/// - Face ID / reconocimiento facial
/// - Reconocimiento de iris
///
/// **Uso típico:**
/// ```dart
/// final biometric = BiometricService();
/// if (await biometric.isAvailable()) {
///   final authenticated = await biometric.authenticateForLogin();
///   if (authenticated) {
///     // Proceder con login
///   }
/// }
/// ```
class BiometricService {
  /// Instancia única del servicio (patrón Singleton)
  static final BiometricService _instance = BiometricService._internal();

  /// Factory constructor que retorna la instancia singleton
  factory BiometricService() => _instance;

  /// Constructor privado para prevenir instanciación externa
  BiometricService._internal();

  /// Cliente de autenticación local del plugin local_auth
  final LocalAuthentication _auth = LocalAuthentication();

  /// Verifica si el dispositivo soporta y tiene biometría configurada.
  ///
  /// Realiza dos verificaciones:
  /// 1. Si el hardware del dispositivo puede verificar biometría
  /// 2. Si el dispositivo está soportado por el plugin
  ///
  /// Retorna:
  /// - `true`: Si ambas condiciones se cumplen
  /// - `false`: Si falta hardware, no hay soporte, o hay error
  ///
  /// Excepciones manejadas:
  /// - Cualquier error retorna `false` (modo fail-safe)
  /// - Errores se registran en console para debugging
  Future<bool> isAvailable() async {
    try {
      final bool canCheckBiometrics = await _auth.canCheckBiometrics;
      final bool isDeviceSupported = await _auth.isDeviceSupported();

      return canCheckBiometrics && isDeviceSupported;
    } catch (e) {
      print('Error checking biometric availability: $e');
      return false;
    }
  }

  /// Obtiene la lista de tipos de biometría disponibles en el dispositivo.
  ///
  /// Consulta al sistema operativo los sensores biométricos configurados
  /// y disponibles para usar.
  ///
  /// Retorna:
  /// - Lista de [BiometricType]: Tipos disponibles (fingerprint, face, iris, etc.)
  /// - Lista vacía: Si no hay biometría configurada o hay error
  ///
  /// Valores posibles en la lista:
  /// - `BiometricType.fingerprint`: Sensor de huella digital
  /// - `BiometricType.face`: Face ID o reconocimiento facial
  /// - `BiometricType.iris`: Escáner de iris
  /// - `BiometricType.weak`: Métodos biométricos débiles (poco común)
  /// - `BiometricType.strong`: Métodos biométricos fuertes
  ///
  /// Excepciones manejadas:
  /// - Cualquier error retorna lista vacía
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e) {
      print('Error getting available biometrics: $e');
      return [];
    }
  }

  /// Solicita autenticación biométrica al usuario.
  ///
  /// Muestra el diálogo nativo del sistema operativo para autenticación
  /// biométrica (huella, Face ID, etc.) con opciones personalizables.
  ///
  /// Parámetros:
  /// - [localizedReason]: Mensaje mostrado al usuario explicando por qué
  ///   se solicita la autenticación (obligatorio por políticas de privacidad)
  /// - [useErrorDialogs]: Si debe mostrar diálogos de error del sistema
  ///   (default: true)
  /// - [stickyAuth]: Si mantiene el diálogo activo hasta autenticación exitosa
  ///   o cancelación explícita (default: true)
  ///
  /// Retorna:
  /// - `true`: Autenticación exitosa
  /// - `false`: Autenticación fallida, cancelada o error
  ///
  /// Excepciones manejadas:
  /// - [PlatformException] con códigos específicos:
  ///   - `notAvailable`: Biometría no disponible en el dispositivo
  ///   - `notEnrolled`: No hay biometría registrada en el dispositivo
  ///   - `lockedOut`: Demasiados intentos fallidos (bloqueo temporal)
  ///   - `permanentlyLockedOut`: Bloqueo permanente
  /// - Otros errores inesperados
  ///
  /// Nota: Configurado con `biometricOnly: true` para forzar
  /// solo biometría (no PIN/patrón como fallback)
  Future<bool> authenticate({
    String localizedReason = 'Por favor, autentícate para continuar',
    bool useErrorDialogs = true,
    bool stickyAuth = true,
  }) async {
    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          useErrorDialogs: useErrorDialogs,
          stickyAuth: stickyAuth,
          biometricOnly: true,
        ),
      );

      return didAuthenticate;
    } on PlatformException catch (e) {
      if (e.code == auth_error.notAvailable) {
        print('Biometría no disponible');
      } else if (e.code == auth_error.notEnrolled) {
        print('No hay biometría registrada');
      } else if (e.code == auth_error.lockedOut || e.code == auth_error.permanentlyLockedOut) {
        print('Biometría bloqueada');
      } else {
        print('Error de autenticación biométrica: ${e.message}');
      }
      return false;
    } catch (e) {
      print('Error inesperado en autenticación biométrica: $e');
      return false;
    }
  }

  /// Verifica si el dispositivo tiene sensor de huella digital configurado.
  ///
  /// Consulta la lista de biometrías disponibles y busca específicamente
  /// el tipo `fingerprint`.
  ///
  /// Retorna:
  /// - `true`: Si hay sensor de huella disponible
  /// - `false`: Si no hay sensor o no está configurado
  ///
  /// Uso típico:
  /// - Mostrar/ocultar botón de huella en UI
  /// - Decidir qué icono biométrico mostrar
  Future<bool> hasFingerprint() async {
    final biometrics = await getAvailableBiometrics();
    return biometrics.contains(BiometricType.fingerprint);
  }

  /// Verifica si el dispositivo tiene Face ID o reconocimiento facial configurado.
  ///
  /// Consulta la lista de biometrías disponibles y busca específicamente
  /// el tipo `face`.
  ///
  /// Retorna:
  /// - `true`: Si hay Face ID/reconocimiento facial disponible
  /// - `false`: Si no hay sensor o no está configurado
  ///
  /// Uso típico:
  /// - Mostrar icono de Face ID en lugar de huella
  /// - Personalizar mensaje de autenticación según sensor
  Future<bool> hasFaceRecognition() async {
    final biometrics = await getAvailableBiometrics();
    return biometrics.contains(BiometricType.face);
  }

  /// Obtiene un nombre descriptivo en español del tipo de biometría disponible.
  ///
  /// Analiza los sensores biométricos del dispositivo y retorna
  /// un nombre amigable para mostrar en la UI.
  ///
  /// Retorna:
  /// - "Face ID": Si tiene reconocimiento facial (prioridad 1)
  /// - "Huella Digital": Si tiene sensor de huella (prioridad 2)
  /// - "Reconocimiento de Iris": Si tiene escáner de iris (prioridad 3)
  /// - "Biometría": Valor genérico si no hay sensores o tipo desconocido
  ///
  /// Orden de prioridad:
  /// Face ID > Huella > Iris > Genérico
  ///
  /// Uso típico:
  /// - Personalizar texto de botones ("Usar Face ID", "Usar Huella")
  /// - Mensajes informativos al usuario
  Future<String> getBiometricTypeName() async {
    final biometrics = await getAvailableBiometrics();

    if (biometrics.isEmpty) return 'Biometría';

    if (biometrics.contains(BiometricType.face)) {
      return 'Face ID';
    } else if (biometrics.contains(BiometricType.fingerprint)) {
      return 'Huella Digital';
    } else if (biometrics.contains(BiometricType.iris)) {
      return 'Reconocimiento de Iris';
    } else {
      return 'Biometría';
    }
  }

  /// Solicita autenticación biométrica con mensaje específico para login.
  ///
  /// Método de conveniencia que llama a [authenticate] con mensaje
  /// predefinido optimizado para flujo de inicio de sesión.
  ///
  /// Retorna:
  /// - `true`: Autenticación exitosa
  /// - `false`: Autenticación fallida o cancelada
  ///
  /// Configuración:
  /// - Mensaje: "Autentícate para iniciar sesión"
  /// - Diálogos de error habilitados
  /// - Sticky auth habilitado (requiere cancelación explícita)
  Future<bool> authenticateForLogin() async {
    return await authenticate(
      localizedReason: 'Autentícate para iniciar sesión',
      useErrorDialogs: true,
      stickyAuth: true,
    );
  }

  /// Solicita autenticación para habilitar el acceso biométrico.
  ///
  /// Método de conveniencia para el flujo de configuración/habilitación
  /// de autenticación biométrica en la app.
  ///
  /// Retorna:
  /// - `true`: Autenticación exitosa
  /// - `false`: Autenticación fallida o cancelada
  ///
  /// Uso típico:
  /// - Pantalla de configuración de seguridad
  /// - Primera vez que se habilita biometría
  /// - Verificar identidad antes de activar la función
  Future<bool> authenticateToEnable() async {
    return await authenticate(
      localizedReason: 'Autentícate para habilitar el acceso biométrico',
      useErrorDialogs: true,
      stickyAuth: true,
    );
  }

  /// Solicita autenticación biométrica para una acción sensible específica.
  ///
  /// Método flexible para operaciones que requieren confirmación biométrica
  /// con mensaje personalizado según la acción.
  ///
  /// Parámetros:
  /// - [action]: Descripción de la acción a realizar (se incluye en el mensaje)
  ///
  /// Retorna:
  /// - `true`: Autenticación exitosa, puede proceder con la acción
  /// - `false`: Autenticación fallida, denegar acción
  ///
  /// Ejemplos de uso:
  /// ```dart
  /// // Para eliminar cuenta
  /// await biometric.authenticateForSensitiveAction('eliminar tu cuenta');
  ///
  /// // Para cambiar contraseña
  /// await biometric.authenticateForSensitiveAction('cambiar contraseña');
  ///
  /// // Para autorizar pago
  /// await biometric.authenticateForSensitiveAction('confirmar el pago');
  /// ```
  Future<bool> authenticateForSensitiveAction(String action) async {
    return await authenticate(
      localizedReason: 'Autentícate para $action',
      useErrorDialogs: true,
      stickyAuth: true,
    );
  }
}
