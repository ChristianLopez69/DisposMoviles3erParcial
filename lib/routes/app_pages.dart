import 'package:get/get.dart';

import '../core/constants/app_roles.dart';
import '../features/auth/bindings/auth_binding.dart';
import '../features/auth/pages/login_page.dart';
import '../features/auth/pages/register_page.dart';
import 'app_routes.dart';
import 'destination_placeholder_page.dart';
import 'role_guard.dart';

/// Tabla central de rutas, vistas, bindings y controles básicos de acceso.
class AppPages {
  AppPages._();

  static const String initial = AppRoutes.login;

  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage<dynamic>(
      name: AppRoutes.login,
      page: LoginPage.new,
      binding: AuthBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.register,
      page: RegisterPage.new,
      binding: AuthBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.home,
      page: () => const DestinationPlaceholderPage(
        title: 'Tus reportes',
        description: 'El espacio del estudiante se completará en la Fase 3.',
      ),
      binding: AuthBinding(),
      middlewares: <GetMiddleware>[
        RoleGuard(allowedRoles: <String>[AppRoles.student]),
      ],
    ),
    GetPage<dynamic>(
      name: AppRoutes.adminHome,
      page: () => const DestinationPlaceholderPage(
        title: 'Administración',
        description: 'La gestión de incidencias se completará en la Fase 3.',
      ),
      binding: AuthBinding(),
      middlewares: <GetMiddleware>[
        RoleGuard(allowedRoles: <String>[AppRoles.admin]),
      ],
    ),
    GetPage<dynamic>(
      name: AppRoutes.createReport,
      page: () => const DestinationPlaceholderPage(
        title: 'Nuevo reporte',
        description: 'El formulario de reporte se implementará en la Fase 3.',
      ),
      binding: AuthBinding(),
      middlewares: <GetMiddleware>[
        RoleGuard(allowedRoles: <String>[AppRoles.admin, AppRoles.student]),
      ],
    ),
    GetPage<dynamic>(
      name: AppRoutes.reportDetail,
      page: () => const DestinationPlaceholderPage(
        title: 'Detalle del reporte',
        description:
            'La vista de seguimiento del reporte se implementará en la Fase 3.',
      ),
      binding: AuthBinding(),
      middlewares: <GetMiddleware>[
        RoleGuard(allowedRoles: <String>[AppRoles.admin, AppRoles.student]),
      ],
    ),
  ];
}
