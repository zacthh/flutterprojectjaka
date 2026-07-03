class LeaveRequest {
  final String id;
  final String type; // 'Sakit', 'Izin', 'Cuti'
  final DateTime date;
  final DateTime? dateTo;
  final String reason;
  final DateTime createdAt;
  final bool isSynced;
  final String? documentPhoto;
  final String status;

  LeaveRequest({
    required this.id,
    required this.type,
    required this.date,
    this.dateTo,
    required this.reason,
    required this.createdAt,
    this.isSynced = true,
    this.documentPhoto,
    this.status = 'Pending',
  });

  LeaveRequest copyWith({
    String? id,
    String? type,
    DateTime? date,
    DateTime? dateTo,
    String? reason,
    DateTime? createdAt,
    bool? isSynced,
    String? documentPhoto,
    String? status,
  }) {
    return LeaveRequest(
      id: id ?? this.id,
      type: type ?? this.type,
      date: date ?? this.date,
      dateTo: dateTo ?? this.dateTo,
      reason: reason ?? this.reason,
      createdAt: createdAt ?? this.createdAt,
      isSynced: isSynced ?? this.isSynced,
      documentPhoto: documentPhoto ?? this.documentPhoto,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'date': date.toIso8601String(),
      'dateTo': dateTo?.toIso8601String(),
      'reason': reason,
      'createdAt': createdAt.toIso8601String(),
      'isSynced': isSynced,
      'documentPhoto': documentPhoto,
      'status': status,
    };
  }

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: json['id'],
      type: json['type'],
      date: DateTime.parse(json['date']),
      dateTo: json['dateTo'] != null ? DateTime.parse(json['dateTo']) : null,
      reason: json['reason'],
      createdAt: DateTime.parse(json['createdAt']),
      isSynced: json['isSynced'] ?? true,
      documentPhoto: json['documentPhoto'],
      status: json['status'] ?? 'Pending',
    );
  }
}
