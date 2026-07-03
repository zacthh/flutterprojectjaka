class ApiResponseParser {
  static Map<String, dynamic> dataMap(dynamic responseData) {
    dynamic data = responseData;
    if (data is Map) {
      data = data['data'] ?? data['user'] ?? data['profile'] ?? data;
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  static List<Map<String, dynamic>> dataList(dynamic responseData) {
    dynamic data = responseData;
    for (var i = 0; i < 3; i++) {
      if (data is! Map) break;
      data =
          data['data'] ??
          data['history'] ??
          data['absen'] ??
          data['attendance'] ??
          data['items'] ??
          data['records'];
    }
    if (data is List) {
      return data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return <Map<String, dynamic>>[];
  }

  static String? token(dynamic responseData) {
    if (responseData is! Map) return null;
    final data = responseData['data'];
    final rawToken =
        responseData['token'] ??
        responseData['access_token'] ??
        (data is Map ? data['token'] ?? data['access_token'] : null);
    final token = rawToken?.toString();
    if (token == null || token.isEmpty) return null;
    return token;
  }
}
