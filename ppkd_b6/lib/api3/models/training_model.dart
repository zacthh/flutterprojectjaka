class TrainingModel {
  final int id;
  final String title;
  final String? description;
  final int? participantCount;
  final String? standard;
  final int? duration;
  final String? createdAt;
  final String? updatedAt;

  TrainingModel({
    required this.id,
    required this.title,
    this.description,
    this.participantCount,
    this.standard,
    this.duration,
    this.createdAt,
    this.updatedAt,
  });

  factory TrainingModel.fromJson(Map<String, dynamic> json) {
    return TrainingModel(
      // Null-safe parsing: hindari TypeError kalau API berubah
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      title:
          json['title']?.toString() ??
          json['name']?.toString() ??
          'Training ${json['id']}',
      description: json['description']?.toString(),
      participantCount: json['participant_count'] is int
          ? json['participant_count'] as int
          : int.tryParse(json['participant_count']?.toString() ?? ''),
      standard: json['standard']?.toString(),
      duration: json['duration'] is int
          ? json['duration'] as int
          : int.tryParse(json['duration']?.toString() ?? ''),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}
