import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../screens/calendar_screen.dart';
import '../exceptions/api_exception.dart';
import '../models/attendance_model.dart';
import '../models/leave_request_model.dart';
import '../models/user_model.dart';
import '../services/api_response_parser.dart';
import '../services/api_services.dart';
import '../services/app_strings.dart';
import '../services/leave_service.dart';
import '../services/local_storage_service.dart';
import '../theme/app_theme.dart';
import 'attendance_history_screen.dart';
import 'attendance_map_screen.dart';
import 'current_location_map_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String? languageCode;
  final VoidCallback? onProfileTap;
  const DashboardScreen({super.key, this.languageCode, this.onProfileTap});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  final bool _isSubmitting = false;
  UserModel? _user;
  List<AttendanceModel> _history = [];
  List<LeaveRequest> _leaveRequests = [];
  String? _profileError;
  String? _historyError;
  String _currentLang = 'id';

  @override
  void initState() {
    super.initState();
    if (widget.languageCode != null) {
      _currentLang = widget.languageCode!;
    } else {
      _loadLanguage();
    }
    _loadDashboard();
  }

  @override
  void didUpdateWidget(DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.languageCode != null && widget.languageCode != _currentLang) {
      setState(() {
        _currentLang = widget.languageCode!;
      });
    }
  }

  Future<void> _loadLanguage() async {
    final lang = await LocalStorageService.getLanguage();
    if (mounted) setState(() => _currentLang = lang);
  }

  Future<void> _loadDashboard({bool isRefresh = false}) async {
    setState(() {
      if (!isRefresh) _isLoading = true;
      _profileError = null;
      _historyError = null;
    });

    try {
      final profileResponse = await _apiService.getProfile();

      if (!mounted) return;
      setState(() {
        _user = UserModel.fromJson(
          ApiResponseParser.dataMap(profileResponse.data),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _profileError = e.toString());
    } finally {
      await _syncOfflineLeaves();
      await _loadHistory();
      await _loadLeaves();
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _syncOfflineLeaves() async {
    try {
      final leaves = await LeaveService.getAll();
      final unsyncedLeaves = leaves.where((l) => !l.isSynced).toList();
      if (unsyncedLeaves.isEmpty) return;

      for (final leave in unsyncedLeaves) {
        try {
          final requestDateStr = DateFormat('yyyy-MM-dd').format(leave.date);
          final reasonWithPrefix = '[${leave.type}] ${leave.reason}';

          await _apiService.submitLeave(
            date: requestDateStr,
            reason: reasonWithPrefix,
          );

          final updated = leave.copyWith(isSynced: true);
          await LeaveService.update(updated);
        } catch (_) {
          break; // Stop syncing if any error occurs (offline/server issues)
        }
      }
    } catch (_) {}
  }

  Future<void> _loadLeaves() async {
    final leaves = await LeaveService.getAll();
    if (mounted) {
      setState(() {
        _leaveRequests = leaves;
      });
    }
  }

  Future<void> _loadHistory() async {
    try {
      final historyResponse = await _apiService.getAttendanceHistory();
      if (!mounted) return;
      setState(() {
        _history = ApiResponseParser.dataList(
          historyResponse.data,
        ).map((item) => AttendanceModel.fromJson(item)).toList();
        _historyError = null;
      });
    } catch (e) {
      if (!mounted) return;
      final isEndpointMissing = e is ApiException && e.statusCode == 404;
      setState(() {
        _history = [];
        _historyError = isEndpointMissing ? null : e.toString();
      });
    }
  }

  Future<void> _navigateToMapAttendance({required bool checkIn}) async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CurrentLocationMapScreen(
          isCheckInMode: true,
          isCheckIn: checkIn,
          lang: _currentLang,
        ),
      ),
    );

    if (success == true) {
      _loadDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    Widget content;

    if (_isLoading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (_profileError != null) {
      content = _ErrorState(message: _profileError!, onRetry: _loadDashboard);
    } else {
      final summary = AttendanceSummary.fromHistory(_history);
      final today = summary.today;

      content = RefreshIndicator(
        onRefresh: () => _loadDashboard(isRefresh: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            12,
            kToolbarHeight + 12,
            12,
            100,
          ), // Reduced outer padding
          children: [
            _HeaderCard(
              user: _user,
              lang: _currentLang,
              onProfileTap: widget.onProfileTap,
            ),
            const SizedBox(height: 8),
            _TodayAttendanceCard(
              attendance: today,
              isSubmitting: _isSubmitting,
              onCheckIn: () => _navigateToMapAttendance(checkIn: true),
              onCheckOut: () => _navigateToMapAttendance(checkIn: false),
              lang: _currentLang,
              onOpenMap:
                  today?.displayLatitude != null &&
                      today?.displayLongitude != null
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AttendanceMapScreen(
                            attendance: today!,
                            lang: _currentLang,
                          ),
                        ),
                      );
                    }
                  : null,
            ),
            const SizedBox(height: 8),
            if (_historyError != null) ...[
              _InlineErrorCard(message: _historyError!, onRetry: _loadHistory),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: AppStrings.get('total', _currentLang),
                    value: summary.total.toString(),
                    icon: Icons.event_available,
                    color: const Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatTile(
                    label: AppStrings.get('check_in_label', _currentLang),
                    value: summary.checkedIn.toString(),
                    icon: Icons.login,
                    color: const Color(0xFF059669),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatTile(
                    label: AppStrings.get('check_out_label', _currentLang),
                    value: summary.checkedOut.toString(),
                    icon: Icons.logout,
                    color: const Color(0xFFDC2626),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatTile(
                    label: AppStrings.get('leave_label', _currentLang),
                    value: _leaveRequests.length.toString(),
                    icon: Icons.sick,
                    color: const Color(0xFFD97706),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.get('recent_history', _currentLang),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: txtColor,
                  ),
                ),
                if (_history.length > 5)
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AttendanceHistoryScreen(),
                        ),
                      );
                    },
                    child: Text(
                      AppStrings.get('see_all', _currentLang),
                      style: TextStyle(
                        color: isDark
                            ? Colors.white70
                            : const Color(0xFF6366F1),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_history.isEmpty)
              _EmptyHistory(lang: _currentLang)
            else
              ..._history
                  .take(3)
                  .map(
                    (e) => _RecentAttendanceTile(
                      attendance: e,
                      lang: _currentLang,
                    ),
                  ),
            if (_history.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AttendanceHistoryScreen(),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.history,
                    size: 16,
                    color: isDark ? Colors.white70 : const Color(0xFF6366F1),
                  ),
                  label: Text(
                    AppStrings.get('view_all_history', _currentLang),
                    style: TextStyle(
                      color: isDark ? Colors.white70 : const Color(0xFF6366F1),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return GlassBackground(child: content);
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.user,
    required this.lang,
    this.onProfileTap,
  });

  final UserModel? user;
  final String lang;
  final VoidCallback? onProfileTap;

  ImageProvider? _getProfileImage(String? value) {
    if (value == null || value.isEmpty) return null;
    if (value.startsWith('data:image')) {
      return MemoryImage(base64Decode(value.split(',').last));
    }
    if (value.startsWith('http')) return NetworkImage(value);
    final path = value.startsWith('/') ? value.substring(1) : value;
    return NetworkImage('${ApiService.baseWebUrl}/$path');
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12
        ? AppStrings.get('greeting_morning', lang)
        : hour < 15
        ? AppStrings.get('greeting_afternoon', lang)
        : hour < 18
        ? AppStrings.get('greeting_evening', lang)
        : AppStrings.get('greeting_night', lang);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    return GlassCard(
      padding: EdgeInsets.all(12),
      child: Row(
        children: [
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.25)
                      : const Color(0xFF475569).withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: CircleAvatar(
                radius: 20,
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : const Color(
                        0xFF64748B,
                      ), // Slate 500 for better contrast with white pixel art
                backgroundImage: _getProfileImage(user?.profilePhoto),
                child: user?.profilePhoto == null || user!.profilePhoto!.isEmpty
                    ? Icon(
                        Icons.person,
                        color: isDark ? txtColor : Colors.white,
                        size: 20,
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greeting, style: TextStyle(color: subColor, fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                  user?.name ?? '-',
                  style: TextStyle(
                    color: txtColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat(
                    'EEEE, d MMMM yyyy',
                    lang == 'id' ? 'id_ID' : 'en_US',
                  ).format(now),
                  style: TextStyle(color: subColor, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AppStrings.get('calendar_title', lang),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CalendarScreen()),
              );
            },
            icon: Icon(Icons.calendar_month, color: txtColor, size: 24),
          ),
        ],
      ),
    );
  }
}

class _TodayAttendanceCard extends StatelessWidget {
  const _TodayAttendanceCard({
    required this.attendance,
    required this.isSubmitting,
    required this.onCheckIn,
    required this.onCheckOut,
    required this.onOpenMap,
    required this.lang,
  });

  final AttendanceModel? attendance;
  final bool isSubmitting;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;
  final VoidCallback? onOpenMap;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.today, color: txtColor),
              const SizedBox(width: 8),
              Text(
                AppStrings.get('today_attendance', lang),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: txtColor,
                ),
              ),
              const Spacer(),
              if (onOpenMap != null)
                IconButton(
                  tooltip: AppStrings.get('open_map', lang),
                  onPressed: onOpenMap,
                  icon: Icon(Icons.map_outlined, color: txtColor),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TimeInfo(
                  label: AppStrings.get('check_in_label', lang),
                  value: attendance?.checkInTime ?? '-',
                  icon: Icons.login,
                ),
              ),
              Expanded(
                child: _TimeInfo(
                  label: AppStrings.get('check_out_label', lang),
                  value: attendance?.checkOutTime ?? '-',
                  icon: Icons.logout,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.get('gps_hint', lang),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: subColor, fontSize: 10),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GlassPrimaryButton(
                  onPressed: isSubmitting ? null : onCheckIn,
                  label: AppStrings.get('check_in_label', lang),
                  icon: Icons.login,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassPrimaryButton(
                  onPressed: isSubmitting ? null : onCheckOut,
                  label: AppStrings.get('check_out_label', lang),
                  icon: Icons.logout,
                  isSecondary: true,
                ),
              ),
            ],
          ),
          if (isSubmitting) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}

class _TimeInfo extends StatelessWidget {
  const _TimeInfo({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    return Row(
      children: [
        Icon(icon, size: 20, color: subColor),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: subColor, fontSize: 12)),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: txtColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: txtColor,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: subColor,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _RecentAttendanceTile extends StatelessWidget {
  const _RecentAttendanceTile({required this.attendance, required this.lang});

  final AttendanceModel attendance;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    final hasCheckIn = attendance.hasCheckIn;
    final statusColor = hasCheckIn ? Colors.green : Colors.redAccent;
    final statusText = hasCheckIn
        ? AppStrings.get('status_present', lang)
        : AppStrings.get('status_absent', lang);

    String formattedDate = attendance.date;
    try {
      final parsed = DateTime.parse(attendance.date);
      formattedDate = DateFormat(
        'd MMMM yyyy',
        lang == 'id' ? 'id_ID' : 'en_US',
      ).format(parsed);
    } catch (_) {}

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 14, color: subColor),
                    const SizedBox(width: 8),
                    Text(
                      formattedDate,
                      style: TextStyle(
                        color: txtColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.login, size: 14, color: Colors.green),
                      const SizedBox(width: 6),
                      Text(
                        '${AppStrings.get('check_in_label', lang)}: ${attendance.checkInTime ?? '-'}',
                        style: TextStyle(color: subColor, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.logout,
                        size: 14,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${AppStrings.get('check_out_label', lang)}: ${attendance.checkOutTime ?? '-'}',
                        style: TextStyle(color: subColor, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  final String lang;
  const _EmptyHistory({required this.lang});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 18, color: subColor),
          const SizedBox(width: 8),
          Text(
            AppStrings.get('no_history', lang),
            style: TextStyle(color: subColor, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _InlineErrorCard extends StatelessWidget {
  const _InlineErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.2),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            GlassPrimaryButton(onPressed: onRetry, label: 'Coba Lagi'),
          ],
        ),
      ),
    );
  }
}
