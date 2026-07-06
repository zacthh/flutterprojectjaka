class UserModel {
  final int id;
  final String name;
  final String email;
  final String? batch;
  final String? training;
  final String? profilePhoto;
  final String? emailVerifiedAt;
  final String? createdAt;
  final String? updatedAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.batch,
    this.training,
    this.profilePhoto,
    this.emailVerifiedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _asInt(json['id']),
      name: json['name']?.toString() ?? '-',
      email: json['email']?.toString() ?? '-',
      batch: _extractName(
        json['batch'] ?? json['batch_name'] ?? json['batch_ke'],
      ),
      training: _extractName(
        json['training'] ??
            json['training_name'] ??
            json['training_title'] ??
            json['pelatihan'],
      ),
      profilePhoto:
          (json['profile_photo_url'] ??
                  json['profile_photo'] ??
                  json['photo'] ??
                  json['avatar'])
              ?.toString(),
      emailVerifiedAt: json['email_verified_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'batch': batch,
      'training': training,
      'profile_photo': profilePhoto,
      'email_verified_at': emailVerifiedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String? _extractName(dynamic value) {
    if (value == null) return null;
    if (value is Map) {
      return (value['name'] ??
              value['title'] ??
              value['batch_ke'] ??
              value['batch'])
          ?.toString();
    }
    final text = value.toString();
    if (text.isEmpty || text == 'null') return null;
    return text;
  }
}
