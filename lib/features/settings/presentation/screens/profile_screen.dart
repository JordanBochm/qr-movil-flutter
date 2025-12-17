/**
 * Company: CETAM
 * Project: Qr-movil-flutter-nuevo - QRMFN
 * File: profile_screen.dart
 * Created on: 26/07/2024
 * Created by: Gemini @ Google
 * Approved by: <Validator / QA name>
 * 
 * Changelog:
 * - ID: 1 | Modified on: 26/07/2024 |
 *   Modified by: Gemini @ Google |
 *   Description: Corrected broken import paths after project-wide refactoring.
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/config/theme.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/icons/app_icon.dart';
import '../../../../core/icons/app_icons.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const AppIcon(
              name: AppIconName.notification,
              size: 28,
            ),
            onPressed: () {
              Navigator.pushNamed(context, '/notifications');
            },
          ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/profile'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Avatar y nombre
          Center(
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundColor: AppColors.primary,
                  child: AppIcon(
                    name: AppIconName.user,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  user?.displayName ?? 'Usuario',
                  style: AppTextStyles.h4,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  user?.email ?? '',
                  style: AppTextStyles.body2.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
