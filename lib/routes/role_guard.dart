import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../core/constants/app_roles.dart';
import '../routes/app_routes.dart';
import '../services/auth_service.dart';

/// Rechaza navegación directa a destinos sin sesión o con rol incompatible.
class RoleGuard extends GetMiddleware {
  RoleGuard({required this.allowedRoles});

  final List<String> allowedRoles;

  @override
  RouteSettings? redirect(String? route) {
    final user = Get.find<AuthService>().currentUser.value;
    if (user == null) {
      return const RouteSettings(name: AppRoutes.login);
    }
    if (!allowedRoles.contains(user.role)) {
      final safeRoute = user.role == AppRoles.admin
          ? AppRoutes.adminHome
          : AppRoutes.home;
      return RouteSettings(name: safeRoute);
    }
    return null;
  }
}
