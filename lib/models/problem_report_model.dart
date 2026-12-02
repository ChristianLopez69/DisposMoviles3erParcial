import '../core/constants/database_constants.dart';

class ProblemReportModel {
  const ProblemReportModel({
    required this.id,
    required this.userId,
    required this.reporterType,
    required this.title,
    required this.description,
    required this.location,
    required this.category,
    required this.urgency,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.imagePath,
    this.aiAnalysis,
  });

  final String id;
  final String userId;
  final String reporterType;
  final String title;
  final String description;
  final String location;
  final String category;
  final String urgency;
  final String status;
  final String? imagePath;
  final String? aiAnalysis;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      DatabaseConstants.id: id,
      DatabaseConstants.userId: userId,
      DatabaseConstants.reporterType: reporterType,
      DatabaseConstants.title: title,
      DatabaseConstants.description: description,
      DatabaseConstants.location: location,
      DatabaseConstants.category: category,
      DatabaseConstants.urgency: urgency,
      DatabaseConstants.status: status,
      DatabaseConstants.imagePath: imagePath,
      DatabaseConstants.aiAnalysis: aiAnalysis,
      DatabaseConstants.createdAt: createdAt.toUtc().toIso8601String(),
      DatabaseConstants.updatedAt: updatedAt.toUtc().toIso8601String(),
    };
  }

  factory ProblemReportModel.fromMap(Map<String, Object?> map) {
    return ProblemReportModel(
      id: map[DatabaseConstants.id] as String,
      userId: map[DatabaseConstants.userId] as String,
      reporterType: map[DatabaseConstants.reporterType] as String,
      title: map[DatabaseConstants.title] as String,
      description: map[DatabaseConstants.description] as String,
      location: map[DatabaseConstants.location] as String,
      category: map[DatabaseConstants.category] as String,
      urgency: map[DatabaseConstants.urgency] as String,
      status: map[DatabaseConstants.status] as String,
      imagePath: map[DatabaseConstants.imagePath] as String?,
      aiAnalysis: map[DatabaseConstants.aiAnalysis] as String?,
      createdAt: DateTime.parse(map[DatabaseConstants.createdAt] as String),
      updatedAt: DateTime.parse(map[DatabaseConstants.updatedAt] as String),
    );
  }

  ProblemReportModel copyWith({
    String? id,
    String? userId,
    String? reporterType,
    String? title,
    String? description,
    String? location,
    String? category,
    String? urgency,
    String? status,
    String? imagePath,
    String? aiAnalysis,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool clearImagePath = false,
    bool clearAiAnalysis = false,
  }) {
    return ProblemReportModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      reporterType: reporterType ?? this.reporterType,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      category: category ?? this.category,
      urgency: urgency ?? this.urgency,
      status: status ?? this.status,
      imagePath: clearImagePath ? null : imagePath ?? this.imagePath,
      aiAnalysis: clearAiAnalysis ? null : aiAnalysis ?? this.aiAnalysis,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
