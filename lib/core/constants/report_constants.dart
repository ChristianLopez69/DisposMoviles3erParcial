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
