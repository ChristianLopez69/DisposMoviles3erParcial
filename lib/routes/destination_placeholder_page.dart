import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/constants/app_roles.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../features/auth/controllers/auth_controller.dart';
import '../services/auth_service.dart';
import 'app_routes.dart';

/// Destino temporal que mantiene navegación comprobable hasta la Fase 3.
class DestinationPlaceholderPage extends StatelessWidget {
  const DestinationPlaceholderPage({
    required this.title,
    required this.description,
    super.key,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final user = Get.find<AuthService>().currentUser.value;
    final isAdmin = user?.role == AppRoles.admin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CAMPUS PULSE'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: Get.find<AuthController>().logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isAdmin ? 'ACCESS / ADMIN' : 'ACCESS / STUDENT',
                      style: AppTextStyles.metadata,
                    ),
                    const SizedBox(height: 12),
                    Text(title, style: AppTextStyles.headline),
                    const SizedBox(height: 10),
                    Text(description, style: AppTextStyles.bodySecondary),
                    const SizedBox(height: 20),
                    Text(
                      user?.email ?? 'Sesión no disponible',
                      style: AppTextStyles.metadata,
                    ),
                    const SizedBox(height: 22),
                    if (!isAdmin)
                      ElevatedButton.icon(
                        onPressed: () => Get.toNamed(AppRoutes.createReport),
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: const Text('INICIAR REPORTE'),
                      )
                    else
                      const Row(
                        children: <Widget>[
                          Icon(
                            Icons.admin_panel_settings_outlined,
                            color: AppColors.secondary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Panel administrativo — Fase 3',
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
