import 'package:get/get.dart';

import '../core/constants/app_roles.dart';
import '../features/auth/bindings/auth_binding.dart';
import '../features/auth/pages/login_page.dart';
import '../features/auth/pages/register_page.dart';
import '../features/home/bindings/home_binding.dart';
import '../features/home/pages/home_page.dart';
import '../features/report_create/bindings/create_report_binding.dart';
import '../features/report_create/pages/create_report_page.dart';
import '../features/report_detail/bindings/report_detail_binding.dart';
import '../features/report_detail/pages/report_detail_page.dart';
import 'app_routes.dart';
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
      page: HomePage.new,
      binding: HomeBinding(),
      middlewares: <GetMiddleware>[
        RoleGuard(allowedRoles: <String>[AppRoles.student, AppRoles.admin]),
      ],
    ),
    GetPage<dynamic>(
      name: AppRoutes.adminHome,
      page: HomePage.new,
      binding: HomeBinding(),
      middlewares: <GetMiddleware>[
        RoleGuard(allowedRoles: <String>[AppRoles.admin]),
      ],
    ),
    GetPage<dynamic>(
      name: AppRoutes.createReport,
      page: CreateReportPage.new,
      binding: CreateReportBinding(),
      middlewares: <GetMiddleware>[
        RoleGuard(allowedRoles: <String>[AppRoles.admin, AppRoles.student]),
      ],
    ),
    GetPage<dynamic>(
      name: AppRoutes.reportDetail,
      page: ReportDetailPage.new,
      binding: ReportDetailBinding(),
      middlewares: <GetMiddleware>[
        RoleGuard(allowedRoles: <String>[AppRoles.admin, AppRoles.student]),
      ],
    ),
  ];
}
