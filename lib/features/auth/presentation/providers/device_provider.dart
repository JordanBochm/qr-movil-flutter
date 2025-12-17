/**
 * Company: CETAM
 * Project: Qr-movil-flutter-nuevo - QRMFN
 * File: device_provider.dart
 * Created on: 26/07/2024
 * Created by: Gemini @ Google
 * Approved by: <Validator / QA name>
 * 
 * Changelog:
 * - ID: 1 | Modified on: 26/07/2024 |
 *   Modified by: Gemini @ Google |
 *   Description: Corrected broken import paths and standardized constant naming.
 */

import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../../../../core/connection/api_service.dart';
import '../../data/models/mobile_user.dart';

class DeviceProvider extends ChangeNotifier {
  String? _deviceId;
  MobileUser? _mobileUser;
  bool _isInitialized = false;

  String? get deviceId => _deviceId;
  MobileUser? get mobileUser => _mobileUser;
  bool get isInitialized => _isInitialized;

  static const String _DEVICE_ID_KEY = 'device_id';
  static const String _APP_VERSION = '1.0.0';

  Future<void> initialize() async {
    try {
      // Obtener o generar device ID
      await _loadOrGenerateDeviceId();

      // Obtener información del dispositivo
      final deviceInfo = await _getDeviceInfo();

      // Configurar el device ID en el ApiService primero
      ApiService.setDeviceId(_deviceId!);

      // Intentar registrar dispositivo en el backend (modo offline-first)
      try {
        _mobileUser = await ApiService.registerDevice(
          deviceId: _deviceId!,
          fcmToken: null, // Se actualizará después con Firebase
          deviceType: Platform.isAndroid ? 'android' : 'ios',
          deviceModel: deviceInfo['model'],
          osVersion: deviceInfo['osVersion'],
          appVersion: _APP_VERSION,
        );
        print('[OK] Dispositivo registrado en el servidor: $_deviceId');
      } catch (e) {
        print('[WARN] No se pudo conectar al servidor: $e');
        print('Continuando en modo offline con device ID: $_deviceId');
        // Continuar en modo offline sin lanzar excepción
      }

      _isInitialized = true;
      notifyListeners();

      print('[OK] Dispositivo inicializado: $_deviceId');
    } catch (e) {
      print('[ERROR] Error crítico al inicializar dispositivo: $e');
      _isInitialized = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _loadOrGenerateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    _deviceId = prefs.getString(_DEVICE_ID_KEY);

    if (_deviceId == null) {
      // Generar nuevo UUID
      _deviceId = const Uuid().v4();
      await prefs.setString(_DEVICE_ID_KEY, _deviceId!);
      print('Nuevo device ID generado: $_deviceId');
    } else {
      print('Device ID existente: $_deviceId');
    }
  }

  Future<Map<String, String?>> _getDeviceInfo() async {
    final deviceInfoPlugin = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final androidInfo = await deviceInfoPlugin.androidInfo;
      return {
        'model': '${androidInfo.manufacturer} ${androidInfo.model}',
        'osVersion': 'Android ${androidInfo.version.release}',
      };
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfoPlugin.iosInfo;
      return {
        'model': iosInfo.model,
        'osVersion': 'iOS ${iosInfo.systemVersion}',
      };
    }

    return {
      'model': 'Unknown',
      'osVersion': 'Unknown',
    };
  }

  Future<void> clearDeviceData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_DEVICE_ID_KEY);
    _deviceId = null;
    _mobileUser = null;
    _isInitialized = false;
    notifyListeners();
  }
}
