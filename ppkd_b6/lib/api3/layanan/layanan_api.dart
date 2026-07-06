import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';

import '../layar/layar_masuk.dart';
import '../pengecualian/pengecualian_api.dart';
import 'layanan_penyimpanan_lokal.dart';

/// Navigator key global untuk auto-redirect login dari service layer
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class ApiService {
  static const String baseApiUrl = 'https://appabsensi.mobileprojp.com/api';
  static const String baseWebUrl = 'https://appabsensi.mobileprojp.com';

  static String? token;

  ApiService()
    : _dio = Dio(
        BaseOptions(
          baseUrl: baseApiUrl,
          connectTimeout: Duration(seconds: 15),
          receiveTimeout: Duration(seconds: 15),
          headers: {'Accept': 'application/json'},
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          token ??= await LocalStorageService.getToken();
          if (token != null && token!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          handler.next(response);
        },
        onError: (DioException e, handler) async {
          // Auto-logout saat token expired / tidak valid
          if (e.response?.statusCode == 401) {
            token = null;
            await LocalStorageService.clearAll();
            final navigator = appNavigatorKey.currentState;
            if (navigator != null) {
              navigator.pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => LoginScreen()),
                (route) => false,
              );
            }
          }
          handler.next(e);
        },
      ),
    );
  }

  final Dio _dio;

  Future<Response<dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      return await _dio.post(
        '/login',
        data: FormData.fromMap({'email': email, 'password': password}),
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String jenisKelamin,
    required String batchId,
    required String trainingId,
    String? profilePhoto,
  }) async {
    try {
      return await _dio.post(
        '/register',
        data: FormData.fromMap({
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
          'jenis_kelamin': jenisKelamin,
          'batch_id': int.tryParse(batchId),
          'training_id': int.tryParse(trainingId),
          if (profilePhoto != null && profilePhoto.isNotEmpty)
            'profile_photo': profilePhoto,
        }),
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> getProfile() async {
    try {
      return await _dio.get('/profile');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> updateProfile({
    required String name,
    required String email,
  }) async {
    // Berdasarkan Postman collection, endpoint edit profile adalah PUT /profile
    // (bukan /edit-profile yang belum ada di server)
    final payload = {'name': name, 'email': email};
    try {
      return await _dio.put('/profile', data: payload);
    } on DioException catch (e) {
      // Coba /edit-profile sebagai fallback jika /profile tidak support
      if (e.response?.statusCode == 404 || e.response?.statusCode == 405) {
        try {
          return await _dio.put('/edit-profile', data: payload);
        } on DioException catch (e2) {
          throw _handleError(e2);
        }
      }
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> updateProfilePhoto({
    required String base64Image,
  }) async {
    // Gunakan JSON body karena Laravel tidak bisa baca multipart PUT.
    try {
      return await _dio.put(
        '/profile/photo',
        data: {'profile_photo': base64Image},
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> forgotPassword(String email) async {
    try {
      return await _dio.post('/forgot-password', data: {'email': email});
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      return await _dio.post(
        '/reset-password',
        data: {'email': email, 'otp': otp, 'password': newPassword},
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> getTrainings() async {
    try {
      return await _dio.get('/trainings');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> getTrainingById(int id) async {
    try {
      return await _dio.get('/trainings/$id');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> getBatches() async {
    try {
      return await _dio.get('/batches');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> getAllUsers() async {
    try {
      return await _dio.get('/users');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> checkIn({
    required double latitude,
    required double longitude,
  }) async {
    final payload = await _buildAttendancePayload(
      latitude,
      longitude,
      isCheckIn: true,
    );
    // Coba kirim sebagai JSON dulu, fallback ke FormData
    try {
      return await _dio.post('/absen/check-in', data: payload);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ApiException(
          'Endpoint absen masuk belum tersedia di server API.',
          statusCode: 404,
        );
      }
      if (e.response?.statusCode == 422 || e.response?.statusCode == 415) {
        // Fallback: coba dengan FormData
        try {
          return await _dio.post(
            '/absen/check-in',
            data: FormData.fromMap(payload),
          );
        } on DioException catch (e2) {
          throw _handleError(e2);
        }
      }
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> checkOut({
    required double latitude,
    required double longitude,
  }) async {
    final payload = await _buildAttendancePayload(
      latitude,
      longitude,
      isCheckIn: false,
    );
    // Coba kirim sebagai JSON dulu, fallback ke FormData
    try {
      return await _dio.post('/absen/check-out', data: payload);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ApiException(
          'Endpoint absen pulang belum tersedia di server API.',
          statusCode: 404,
        );
      }
      if (e.response?.statusCode == 422 || e.response?.statusCode == 415) {
        // Fallback: coba dengan FormData
        try {
          return await _dio.post(
            '/absen/check-out',
            data: FormData.fromMap(payload),
          );
        } on DioException catch (e2) {
          throw _handleError(e2);
        }
      }
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> getAttendanceHistory() async {
    try {
      return await _dio.get('/absen/history');
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ApiException(
          'Endpoint riwayat absensi belum tersedia di server API.',
          statusCode: 404,
        );
      }
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> deleteAttendance(int id) async {
    try {
      return await _dio.delete('/absen/$id');
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ApiException(
          'Endpoint hapus absen belum tersedia di server API.',
          statusCode: 404,
        );
      }
      throw _handleError(e);
    }
  }

  Future<Response<dynamic>> submitLeave({
    required String date,
    required String reason,
    String? endDate,
    String? type,
  }) async {
    try {
      final payload = <String, dynamic>{'date': date, 'alasan_izin': reason};
      if (endDate != null) {
        payload['date_to'] = endDate;
      }
      if (type != null && type.isNotEmpty) {
        payload['type'] = type;
      }
      return await _dio.post('/izin', data: payload);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ApiException(
          'Endpoint pengajuan izin belum tersedia di server API.',
          statusCode: 404,
        );
      }
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> _buildAttendancePayload(
    double latitude,
    double longitude, {
    required bool isCheckIn,
  }) async {
    final now = DateTime.now();
    String address = "Lokasi dari GPS";
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final parts = [
          place.street,
          place.subLocality,
          place.locality,
        ].where((e) => e != null && e.isNotEmpty).toList();
        if (parts.isNotEmpty) {
          address = parts.join(', ');
        }
      }
    } catch (_) {}

    if (isCheckIn) {
      return {
        'attendance_date': DateFormat('yyyy-MM-dd').format(now),
        'check_in': DateFormat('HH:mm').format(now),
        'check_in_lat': latitude,
        'check_in_lng': longitude,
        'check_in_address': address,
        'status': 'masuk',
      };
    } else {
      return {
        'attendance_date': DateFormat('yyyy-MM-dd').format(now),
        'check_out': DateFormat('HH:mm').format(now),
        'check_out_lat': latitude,
        'check_out_lng': longitude,
        'check_out_address': address,
      };
    }
  }

  ApiException _handleError(DioException e) {
    final data = e.response?.data;
    final statusCode = e.response?.statusCode;

    // Handle response berformat Map (JSON object)
    if (data is Map) {
      // Ambil errors validasi dulu (lebih spesifik)
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = <String>[];
        for (final value in errors.values) {
          if (value is List) {
            messages.addAll(value.map((item) => item.toString()));
          } else if (value != null) {
            messages.add(value.toString());
          }
        }
        if (messages.isNotEmpty) {
          return ApiException(messages.join('\n'), statusCode: statusCode);
        }
      }

      // Ambil pesan generik dari API
      final message = data['message'];
      if (message != null && message.toString().isNotEmpty) {
        return ApiException(message.toString(), statusCode: statusCode);
      }
    }

    if (data is String && data.isNotEmpty) {
      return ApiException(data, statusCode: statusCode);
    }

    // Pesan fallback berdasarkan status code
    final code = statusCode;
    switch (code) {
      case 401:
        return ApiException(
          'Sesi habis, silakan login kembali.',
          statusCode: code,
        );
      case 403:
        return ApiException('Akses ditolak.', statusCode: code);
      case 404:
        return ApiException('Data tidak ditemukan (404).', statusCode: code);
      case 422:
        return ApiException(
          'Data yang dikirim tidak valid (422).',
          statusCode: code,
        );
      case 500:
        return ApiException(
          'Terjadi kesalahan pada server (500). Coba lagi.',
          statusCode: code,
        );
      default:
        if (code != null) {
          return ApiException(
            'Request gagal ($code). Coba lagi.',
            statusCode: code,
          );
        }
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return ApiException('Koneksi timeout. Periksa jaringan internet Anda.');
    }
    if (e.type == DioExceptionType.connectionError) {
      return ApiException(
        'Tidak dapat terhubung ke server. Periksa jaringan internet Anda.',
      );
    }

    return ApiException('Terjadi kesalahan: ${e.message}');
  }
}
