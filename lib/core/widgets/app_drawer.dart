import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../../flutter_gen/app_localizations.dart';

class AppDrawer extends StatelessWidget {
  final String currentRoute;

  const AppDrawer({
    super.key,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.primary,
      child: Column(
        children: [
          // Header con logo y nombre
          SafeArea(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Row(
                children: [
                  // Icono de la aplicación
                  const AppIcon(
                    name: AppIconName.qrScan,
                    size: 40,
                    color: Colors.white,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  // Nombre de la app
                  Text(
                    AppLocalizations.of(context)!.drawer_app_name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Opciones de navegación
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildDrawerItem(
                  context: context,
                  icon: AppIconName.home,
                  selectedIcon: AppIconName.home,
                  title: AppLocalizations.of(context)!.drawer_home,
                  route: '/home',
                  isSelected: currentRoute == '/home',
                ),
                _buildDrawerItem(
                  context: context,
                  icon: AppIconName.business,
                  selectedIcon: AppIconName.business,
                  title: AppLocalizations.of(context)!.drawer_businesses,
                  route: '/all-businesses',
                  isSelected: currentRoute == '/all-businesses',
                ),
                _buildDrawerItem(
                  context: context,
                  icon: AppIconName.map,
                  selectedIcon: AppIconName.map,
                  title: AppLocalizations.of(context)!.drawer_map,
                  route: '/map',
                  isSelected: currentRoute == '/map',
                ),
                _buildDrawerItem(
                  context: context,
                  icon: AppIconName.settings,
                  selectedIcon: AppIconName.settings,
                  title: AppLocalizations.of(context)!.drawer_settings,
                  route: '/settings',
                  isSelected: currentRoute == '/settings',
                ),
                _buildDrawerItem(
                  context: context,
                  icon: AppIconName.premium,
                  selectedIcon: AppIconName.premium,
                  title: AppLocalizations.of(context)!.drawer_subscription,
                  route: '/premium',
                  isSelected: currentRoute == '/premium',
                ),
              ],
            ),
          ),

          // Botón de cerrar sesión
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ListTile(
              leading: const AppIcon(
                name: AppIconName.logout,
                color: Colors.white,
              ),
              title: Text(
                AppLocalizations.of(context)!.drawer_logout_title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              onTap: () async {
                // Mostrar diálogo de confirmación
                final localizations = AppLocalizations.of(context)!;
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(localizations.drawer_logout_title),
                    content: Text(localizations.drawer_logout_message),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: Text(localizations.action_cancel),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        child: Text(localizations.drawer_logout_title),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  if (!context.mounted) return;

                  // Cerrar sesión primero
                  final auth = context.read<AuthProvider>();
                  await auth.logout();

                  // Navegar a login y limpiar toda la pila de navegación
                  if (context.mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      '/login',
                      (route) => false,
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required BuildContext context,
    required AppIconName icon,
    required AppIconName selectedIcon,
    required String title,
    required String route,
    required bool isSelected,
    bool isPremium = false,
    bool hasPremiumAccess = false,
  }) {
    return ListTile(
      leading: AppIcon(
        name: isSelected ? selectedIcon : icon,
        color: Colors.white,
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 16,
              ),
            ),
          ),
          if (isPremium && !hasPremiumAccess) ...[
            const SizedBox(width: 4),
            const AppIcon(
              name: AppIconName.premium,
              size: 16,
              color: AppColors.warning,
            ),
          ],
        ],
      ),
      selected: isSelected,
      selectedTileColor: Colors.white.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      onTap: () {
        if (!isSelected) {
          Navigator.pop(context); // Cerrar el drawer
          Navigator.pushReplacementNamed(context, route);
        } else {
          Navigator.pop(context); // Solo cerrar el drawer si ya estamos en esa ruta
        }
      },
    );
  }
}
