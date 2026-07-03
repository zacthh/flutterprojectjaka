import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/attendance_model.dart';
import '../services/api_response_parser.dart';
import '../services/api_services.dart';
import '../services/app_strings.dart';
import '../theme/app_theme.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  final String? languageCode;
  const AttendanceHistoryScreen({super.key, this.languageCode});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<AttendanceModel>> _historyFuture;

  String _currentLang = 'id';
  String _selectedPeriod = 'week';

  @override
  void initState() {
    super.initState();
    if (widget.languageCode != null) {
      _currentLang = widget.languageCode!;
    }
    _historyFuture = _fetchHistory();
  }

  @override
  void didUpdateWidget(AttendanceHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.languageCode != null && widget.languageCode != _currentLang) {
      setState(() {
        _currentLang = widget.languageCode!;
      });
    }
  }

  Future<List<AttendanceModel>> _fetchHistory() async {
    try {
      final response = await _apiService.getAttendanceHistory();
      final items = ApiResponseParser.dataList(
        response.data,
      ).map((item) => AttendanceModel.fromJson(item)).toList();
      return items;
    } catch (e) {
      final msg = e.toString();
      final isEndpointMissing =
          msg.contains('belum tersedia') ||
          msg.contains('404') ||
          msg.contains('Not Found');
      if (isEndpointMissing) return [];
      rethrow;
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _historyFuture = _fetchHistory();
    });
    await _historyFuture;
  }

  List<AttendanceModel> _getFilteredItems(List<AttendanceModel> dataItems) {
    final now = DateTime.now();

    return dataItems.where((e) {
      try {
        final dt = DateTime.parse(e.date);

        // Exclude future dates
        final targetDateOnly = DateTime(dt.year, dt.month, dt.day);
        final todayDateOnly = DateTime(now.year, now.month, now.day);
        if (targetDateOnly.isAfter(todayDateOnly)) {
          return false;
        }

        if (_selectedPeriod == 'week') {
          final today = DateTime(now.year, now.month, now.day);
          final weekday = today.weekday; // 1 = Monday, 7 = Sunday
          final startOfWeek = today.subtract(Duration(days: weekday - 1));
          final endOfWeek = today.add(Duration(days: 7 - weekday));

          final target = DateTime(dt.year, dt.month, dt.day);
          final inRange =
              target.isAfter(startOfWeek.subtract(const Duration(days: 1))) &&
              target.isBefore(endOfWeek.add(const Duration(days: 1)));
          return inRange;
        } else if (_selectedPeriod == 'month') {
          return dt.year == now.year && dt.month == now.month;
        }
        return true;
      } catch (_) {
        return true;
      }
    }).toList();
  }

  String _calculateAvgCheckIn(List<AttendanceModel> items) {
    int totalMinutes = 0;
    int count = 0;
    for (var item in items) {
      if (item.hasCheckIn &&
          item.checkInTime != null &&
          item.checkInTime != '-') {
        final parts = item.checkInTime!.split(':');
        if (parts.length >= 2) {
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null) {
            totalMinutes += (h * 60 + m);
            count++;
          }
        }
      }
    }
    if (count == 0) return '-';
    final avg = totalMinutes ~/ count;
    final h = (avg ~/ 60).toString().padLeft(2, '0');
    final m = (avg % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);

    final title = AppStrings.get('nav_history', _currentLang);
    final weekLabel = AppStrings.get('filter_this_week', _currentLang);
    final monthLabel = AppStrings.get('filter_this_month', _currentLang);
    final allLabel = AppStrings.get('filter_all', _currentLang);

    return GlassBackground(
      child: FutureBuilder<List<AttendanceModel>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _ErrorState(
              message: snapshot.error.toString(),
              onRetry: _refresh,
              lang: _currentLang,
            );
          }

          final rawItems = snapshot.data ?? [];
          final items = _getFilteredItems(rawItems);
          final total = items.length;
          final hadir = items.where((e) => e.hasCheckIn).length;
          final percentage = total > 0 ? (hadir / total) * 100 : 0.0;
          final avgCheckIn = _calculateAvgCheckIn(items);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 40, 16, 160),
              children: [
                Center(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: txtColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _FilterTabs(
                  selectedPeriod: _selectedPeriod,
                  options: const ['week', 'month', 'all'],
                  labels: [weekLabel, monthLabel, allLabel],
                  onSelect: (val) {
                    setState(() => _selectedPeriod = val);
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        title: AppStrings.get('attendance_count', _currentLang),
                        value: '${percentage.toStringAsFixed(0)}%',
                        icon: Icons.check_circle_outline,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        title: AppStrings.get('check_in_label', _currentLang),
                        value: avgCheckIn,
                        icon: Icons.access_time,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _WeeklyChart(items: items, lang: _currentLang),
                const SizedBox(height: 24),
                Text(
                  AppStrings.get('history', _currentLang),
                  style: TextStyle(
                    color: txtColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  _EmptyHistory(lang: _currentLang)
                else
                  ...items.map(
                    (e) =>
                        _CompactHistoryTile(attendance: e, lang: _currentLang),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  final String selectedPeriod;
  final List<String> options;
  final List<String> labels;
  final ValueChanged<String> onSelect;

  const _FilterTabs({
    required this.selectedPeriod,
    required this.options,
    required this.labels,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: List.generate(options.length, (index) {
        final opt = options[index];
        final label = labels[index];
        final isSelected = opt == selectedPeriod;
        return Expanded(
          child: GestureDetector(
            onTap: () => onSelect(opt),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(
                        0xFF6366F1,
                      ).withValues(alpha: isDark ? 0.8 : 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF6366F1)
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : Colors.black.withValues(alpha: 0.1)),
                ),
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? (isDark ? Colors.white : const Color(0xFF6366F1))
                        : (isDark ? Colors.white70 : Colors.black54),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: txtColor,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: subColor,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  final List<AttendanceModel> items;
  final String lang;

  const _WeeklyChart({required this.items, required this.lang});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    List<double> hours = List.filled(7, 0.0);
    List<Color> colors = List.filled(7, Colors.redAccent);

    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final targetDate = now.subtract(Duration(days: 6 - i));
      final targetDateString = DateFormat('yyyy-MM-dd').format(targetDate);

      final match = items.where((e) => e.date == targetDateString).toList();
      if (match.isNotEmpty) {
        final att = match.first;
        if (att.hasCheckIn &&
            att.hasCheckOut &&
            att.checkInTime != null &&
            att.checkOutTime != null) {
          final inParts = att.checkInTime!.split(':');
          final outParts = att.checkOutTime!.split(':');
          if (inParts.length >= 2 && outParts.length >= 2) {
            final inMin = int.parse(inParts[0]) * 60 + int.parse(inParts[1]);
            final outMin = int.parse(outParts[0]) * 60 + int.parse(outParts[1]);
            if (outMin > inMin) {
              hours[i] = (outMin - inMin) / 60.0;
              colors[i] = hours[i] >= 8.0 ? Colors.green : Colors.orangeAccent;
            } else {
              colors[i] = Colors.redAccent;
            }
          }
        } else if (att.hasCheckIn) {
          hours[i] = 4.0;
          colors[i] = Colors
              .green; // changed from orangeAccent to green for consistent 'Present' status
        }
      }
    }

    final maxHours = hours.reduce((a, b) => a > b ? a : b);
    final chartMax = maxHours < 8.0 ? 8.0 : maxHours;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.get('attendance_trend', lang),
            style: TextStyle(
              color: txtColor,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final targetDate = now.subtract(Duration(days: 6 - i));
                final weekdayKeys = [
                  'day_mon',
                  'day_tue',
                  'day_wed',
                  'day_thu',
                  'day_fri',
                  'day_sat',
                  'day_sun',
                ];
                final weekdayStr = AppStrings.get(
                  weekdayKeys[targetDate.weekday - 1],
                  lang,
                );
                final barHeight = (hours[i] / chartMax) * 100;

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 24,
                      height: barHeight > 0 ? barHeight : 4,
                      decoration: BoxDecoration(
                        color: hours[i] > 0
                            ? colors[i]
                            : (isDark ? Colors.white12 : Colors.black12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      weekdayStr,
                      style: TextStyle(
                        color: subColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactHistoryTile extends StatelessWidget {
  const _CompactHistoryTile({required this.attendance, required this.lang});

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
        child: Row(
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
            if (hasCheckIn)
              Row(
                children: [
                  Text(
                    '${attendance.checkInTime ?? '-'} - ${attendance.checkOutTime ?? '-'}',
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  const SizedBox(width: 8),
                ],
              )
            else
              Row(
                children: [
                  Text(
                    AppStrings.get('no_attendance_record', lang),
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: statusColor.withValues(alpha: 0.3)),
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    required this.lang,
  });

  final String message;
  final Future<void> Function() onRetry;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);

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
              style: TextStyle(color: txtColor),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: Text(AppStrings.get('retry', lang)),
            ),
          ],
        ),
      ),
    );
  }
}
