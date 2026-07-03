import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/leave_request_model.dart';

class LeaveService {
  static const String _storageKey = 'leave_requests';

  static Future<List<LeaveRequest>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString == null) return [];

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((json) => LeaveRequest.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> add(LeaveRequest request) async {
    final prefs = await SharedPreferences.getInstance();
    final currentList = await getAll();
    currentList.add(request);

    final jsonString = jsonEncode(currentList.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, jsonString);
  }

  static Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final currentList = await getAll();
    currentList.removeWhere((req) => req.id == id);

    final jsonString = jsonEncode(currentList.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, jsonString);
  }

  static Future<void> update(LeaveRequest updatedRequest) async {
    final prefs = await SharedPreferences.getInstance();
    final currentList = await getAll();
    final index = currentList.indexWhere((req) => req.id == updatedRequest.id);
    if (index != -1) {
      currentList[index] = updatedRequest;
      final jsonString = jsonEncode(currentList.map((e) => e.toJson()).toList());
      await prefs.setString(_storageKey, jsonString);
    }
  }
}
