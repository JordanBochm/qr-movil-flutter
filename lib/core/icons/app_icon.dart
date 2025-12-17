/**
 * Company: CETAM
 * Project: Qr-movil-flutter-nuevo - QRMFN
 * File: app_icon.dart
 * Created on: 26/07/2024
 * Created by: Gemini @ Google
 * Approved by: <Validator / QA name>
 * 
 * Changelog:
 * - ID: 1 | Modified on: 26/07/2024 |
 *   Modified by: Gemini @ Google |
 *   Description: Refactored to use AppIconName enum and a lookup map (kAppIconMap)
 *                to ensure type safety and adherence to CETAM standards.
 */

import 'package:flutter/material.dart';
import 'app_icons.dart'; // Import the enum and the map

/// Widget estandarizado para mostrar íconos según CETAM v4.0
class AppIcon extends StatelessWidget {
  /// El ícono a mostrar (de AppIconName)
  final AppIconName name;

  /// Tamaño del ícono en píxeles (default: 24)
  final double? size;

  /// Color del ícono (default: color del tema)
  final Color? color;

  /// Permite override del tema semántico
  final String? semanticLabel;

  const AppIcon({
    super.key,
    required this.name,
    this.size,
    this.color,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    // Usa el mapa para encontrar el IconData real. Si no lo encuentra,
    // usa un ícono de "pregunta" como fallback para indicar un error.
    final iconData = kAppIconMap[name] ?? Icons.help_outline;

    return Icon(
      iconData,
      size: size ?? 24.0,
      color: color,
      semanticLabel: semanticLabel,
    );
  }
}
