class AttendanceModel {
  final int id;
  final String date;
  final String? checkInTime;
  final String? checkOutTime;
  final double? checkInLatitude;
  final double? checkInLongitude;
  final double? checkOutLatitude;
  final double? checkOutLongitude;
  final String? address;
  final String? status;

  const AttendanceModel({
    required this.id,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    this.checkInLatitude,
    this.checkInLongitude,
    this.checkOutLatitude,
    this.checkOutLongitude,
    this.address,
    this.status,
  });

  bool get hasCheckIn => checkInTime != null && checkInTime!.isNotEmpty;
  bool get hasCheckOut => checkOutTime != null && checkOutTime!.isNotEmpty;

  double? get displayLatitude => checkOutLatitude ?? checkInLatitude;
  double? get displayLongitude => checkOutLongitude ?? checkInLongitude;

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    final checkInLat = _asDouble(
      json['check_in_latitude'] ??
          json['checkin_latitude'] ??
          json['check_in_lat'] ??
          json['latitude_masuk'] ??
          json['lat_masuk'] ??
          json['latitude'],
    );
    final checkInLng = _asDouble(
      json['check_in_longitude'] ??
          json['checkin_longitude'] ??
          json['check_in_lng'] ??
          json['longitude_masuk'] ??
          json['lng_masuk'] ??
          json['longitude'],
    );

    return AttendanceModel(
      id: _asInt(json['id']),
      date:
          _asText(
            json['date'] ??
                json['tanggal'] ??
                json['created_at'] ??
                json['attendance_date'],
          ) ??
          '-',
      checkInTime: _asText(
        json['check_in'] ??
            json['check_in_time'] ??
            json['jam_masuk'] ??
            json['waktu_masuk'] ??
            json['absen_masuk'],
      ),
      checkOutTime: _asText(
        json['check_out'] ??
            json['check_out_time'] ??
            json['jam_keluar'] ??
            json['jam_pulang'] ??
            json['waktu_keluar'] ??
            json['absen_pulang'],
      ),
      checkInLatitude: checkInLat,
      checkInLongitude: checkInLng,
      checkOutLatitude: _asDouble(
        json['check_out_latitude'] ??
            json['checkout_latitude'] ??
            json['check_out_lat'] ??
            json['latitude_keluar'] ??
            json['latitude_pulang'] ??
            json['lat_pulang'],
      ),
      checkOutLongitude: _asDouble(
        json['check_out_longitude'] ??
            json['checkout_longitude'] ??
            json['check_out_lng'] ??
            json['longitude_keluar'] ??
            json['longitude_pulang'] ??
            json['lng_pulang'],
      ),
      address: _asText(
        json['address'] ??
            json['check_in_address'] ??
            json['check_out_address'] ??
            json['alamat'] ??
            json['location'] ??
            json['lokasi'],
      ),
      status: _asText(json['status'] ?? json['keterangan']),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _asDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static String? _asText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty || text == 'null') return null;
    return text;
  }
}

class AttendanceSummary {
  final int total;
  final int checkedIn;
  final int checkedOut;
  final AttendanceModel? today;

  const AttendanceSummary({
    required this.total,
    required this.checkedIn,
    required this.checkedOut,
    this.today,
  });

  factory AttendanceSummary.fromHistory(List<AttendanceModel> items) {
    final now = DateTime.now();
    final todayKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    AttendanceModel? today;
    for (final item in items) {
      if (item.date.startsWith(todayKey) || item.date.contains(todayKey)) {
        today = item;
        break;
      }
    }

    return AttendanceSummary(
      total: items.length,
      checkedIn: items.where((item) => item.hasCheckIn).length,
      checkedOut: items.where((item) => item.hasCheckOut).length,
      today: today,
    );
  }
}
