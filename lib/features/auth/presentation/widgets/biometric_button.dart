import 'package:flutter/material.dart';
import '../../../../core/icons/app_icon.dart';
import '../../../../core/icons/app_icons.dart';

class BiometricButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String biometricType;

  const BiometricButton({
    super.key,
    required this.onPressed,
    this.biometricType = 'Biometría',
  });

  @override
  Widget build(BuildContext context) {
    AppIconName icon;
    if (biometricType.contains('Face')) {
      icon = AppIconName.faceId;
    } else if (biometricType.contains('Huella')) {
      icon = AppIconName.fingerprint;
    } else {
      icon = AppIconName.security;
    }

    return IconButton(
      onPressed: onPressed,
      icon: AppIcon(name: icon, size: 32),
      color: Theme.of(context).primaryColor,
      tooltip: 'Iniciar sesión con $biometricType',
    );
  }
}
