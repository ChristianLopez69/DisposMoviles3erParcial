/// Estados válidos del ciclo de vida de un reporte.
class ReportStatuses {
  ReportStatuses._();

  static const String pending = 'PENDIENTE';
  static const String inReview = 'EN_REVISION';
  static const String resolved = 'RESUELTO';

  static const List<String> values = <String>[pending, inReview, resolved];
}

/// Niveles de urgencia que pueden asignarse a un reporte.
class ReportUrgencies {
  ReportUrgencies._();

  static const String low = 'BAJA';
  static const String medium = 'MEDIA';
  static const String high = 'ALTA';
  static const String critical = 'CRITICA';

  static const List<String> values = <String>[low, medium, high, critical];
}

/// Categorías de problemas del campus. Es la única lista oficial: la usan el
/// prompt de Gemini, la normalización de su respuesta y el formulario.
class ReportCategories {
  ReportCategories._();

  static const String infrastructure = 'Infraestructura';
  static const String electrical = 'Eléctrico e Iluminación';
  static const String plumbing = 'Plomería / Agua';
  static const String furniture = 'Mobiliario';
  static const String equipment = 'Equipos / TI';
  static const String locksAndWindows = 'Cerraduras y Ventanas';
  static const String climate = 'Climatización / Ventilación';
  static const String cleaning = 'Limpieza';
  static const String greenAreas = 'Áreas Verdes';
  static const String safety = 'Seguridad y Accesibilidad';

  static const List<String> values = <String>[
    infrastructure,
    electrical,
    plumbing,
    furniture,
    equipment,
    locksAndWindows,
    climate,
    cleaning,
    greenAreas,
    safety,
  ];
}
