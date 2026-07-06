import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';


import '../api3/model/model_kehadiran.dart';
import '../api3/model/model_pengajuan_izin.dart';
import '../api3/layanan/layanan_api.dart';
import '../api3/layanan/pengurai_respon_api.dart';
import '../api3/layanan/teks_aplikasi.dart';
import '../api3/layanan/layanan_izin.dart';
import '../api3/layanan/layanan_penyimpanan_lokal.dart';
import '../api3/tema/tema_aplikasi.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  List<AttendanceModel> _attendances = [];
  List<LeaveRequest> _leaves = [];
  bool _isLoading = true;
  String _currentLang = 'id';

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _fetchData();
    _loadLang();
  }

  Future<void> _loadLang() async {
    final lang = await LocalStorageService.getLanguage();
    if (mounted) {
      setState(() {
        _currentLang = lang;
      });
    }
  }

  Future<void> _fetchData() async {
    try {
      final apiService = ApiService();
      final historyResponse = await apiService.getAttendanceHistory();
      final items = ApiResponseParser.dataList(historyResponse.data)
          .map((item) => AttendanceModel.fromJson(item))
          .toList();

      final leaves = await LeaveService.getAll();

      if (mounted) {
        setState(() {
          _attendances = items;
          _leaves = leaves;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<dynamic> _getEventsForDay(DateTime day) {
    return [_getStatusForDay(day)];
  }

  // Returns 0 for nothing, 1 for present, 2 for leave, 3 for absent (missed)
  int _getStatusForDay(DateTime day) {
    final dateStr = DateFormat('yyyy-MM-dd').format(day);
    
    // check attendance
    final attendance = _attendances.cast<AttendanceModel?>().firstWhere(
      (a) => a != null && a.date.startsWith(dateStr),
      orElse: () => null,
    );
    if (attendance != null && attendance.hasCheckIn) {
      return 1;
    }

    // check leave
    final leave = _leaves.cast<LeaveRequest?>().firstWhere(
      (l) => l != null && DateFormat('yyyy-MM-dd').format(l.date) == dateStr,
      orElse: () => null,
    );
    if (leave != null) {
      return 2;
    }

    // check if it's a past weekday with no record
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isPast = day.isBefore(today);
    final isWeekday = day.weekday >= DateTime.monday && day.weekday <= DateTime.friday;

    if (isPast && isWeekday) {
      return 3;
    }

    return 0; // future or weekend
  }

  Widget _buildMarker(BuildContext context, DateTime day, List events) {
    if (events.isEmpty) return const SizedBox();
    final status = events.first as int;
    if (status == 0) return const SizedBox();

    Color markerColor;
    if (status == 1) {
      markerColor = Colors.green;
    } else if (status == 2) {
      markerColor = Colors.orange;
    } else {
      markerColor = Colors.redAccent;
    }

    return Positioned(
      bottom: 6,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: markerColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(AppStrings.get('calendar_title', _currentLang), style: TextStyle(color: txtColor)),
        centerTitle: true,
        iconTheme: IconThemeData(color: txtColor),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: GlassBackground(
        child: SafeArea(
          child: _isLoading
              ? Center(child: CircularProgressIndicator(color: txtColor))
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        child: GlassCard(
                          padding: const EdgeInsets.all(12),
                          child: TableCalendar(
                            firstDay: DateTime.utc(2020, 1, 1),
                            lastDay: DateTime.utc(2030, 12, 31),
                            focusedDay: _focusedDay,
                            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                            onDaySelected: (selectedDay, focusedDay) {
                              setState(() {
                                _selectedDay = selectedDay;
                                _focusedDay = focusedDay;
                              });
                            },
                            eventLoader: _getEventsForDay,
                            calendarBuilders: CalendarBuilders(
                              markerBuilder: _buildMarker,
                              defaultBuilder: (context, day, focusedDay) {
                                return Center(
                                  child: Text(
                                    '${day.day}',
                                    style: TextStyle(color: txtColor),
                                  ),
                                );
                              },
                              outsideBuilder: (context, day, focusedDay) {
                                return Center(
                                  child: Text(
                                    '${day.day}',
                                    style: TextStyle(color: subColor.withValues(alpha: 0.5)),
                                  ),
                                );
                              },
                              disabledBuilder: (context, day, focusedDay) {
                                return Center(
                                  child: Text(
                                    '${day.day}',
                                    style: TextStyle(color: subColor.withValues(alpha: 0.5)),
                                  ),
                                );
                              },
                              selectedBuilder: (context, day, focusedDay) {
                                return Container(
                                  margin: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white.withValues(alpha: 0.3) : const Color(0xFF6366F1).withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${day.day}',
                                      style: TextStyle(color: txtColor, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                );
                              },
                              todayBuilder: (context, day, focusedDay) {
                                return Container(
                                  margin: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFF6366F1).withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF6366F1)),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${day.day}',
                                      style: TextStyle(color: txtColor, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                );
                              },
                            ),
                            daysOfWeekStyle: DaysOfWeekStyle(
                              weekdayStyle: TextStyle(color: txtColor),
                              weekendStyle: const TextStyle(color: Colors.redAccent),
                            ),
                            headerStyle: HeaderStyle(
                              formatButtonVisible: false,
                              titleCentered: true,
                              titleTextStyle: TextStyle(color: txtColor, fontSize: 18, fontWeight: FontWeight.bold),
                              leftChevronIcon: Icon(Icons.chevron_left, color: txtColor),
                              rightChevronIcon: Icon(Icons.chevron_right, color: txtColor),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildLegend(isDark, txtColor, subColor),
                      const SizedBox(height: 16),
                      if (_selectedDay != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: _buildDetailCard(_selectedDay!, isDark, txtColor, subColor),
                        ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildLegend(bool isDark, Color txtColor, Color subColor) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: [
        _legendItem(Colors.green, AppStrings.get('calendar_legend_present', _currentLang), subColor),
        _legendItem(Colors.orange, AppStrings.get('calendar_legend_leave', _currentLang), subColor),
        _legendItem(Colors.redAccent, AppStrings.get('calendar_legend_absent', _currentLang), subColor),
      ],
    );
  }

  Widget _legendItem(Color color, String label, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: textColor, fontSize: 12)),
      ],
    );
  }

  Widget _buildDetailCard(DateTime day, bool isDark, Color txtColor, Color subColor) {
    final status = _getStatusForDay(day);
    final dateStr = DateFormat('yyyy-MM-dd').format(day);

    Widget content;
    if (status == 1) {
      final attendance = _attendances.firstWhere((a) => a.date.startsWith(dateStr));
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 20),
              const SizedBox(width: 8),
              Text(AppStrings.get('present_label', _currentLang), style: TextStyle(color: txtColor, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 8),
          Text('${AppStrings.get('check_in_label', _currentLang)}: ${attendance.checkInTime ?? '-'}', style: TextStyle(color: subColor)),
          Text('${AppStrings.get('check_out_label', _currentLang)}: ${attendance.checkOutTime ?? '-'}', style: TextStyle(color: subColor)),
        ],
      );
    } else if (status == 2) {
      final leave = _leaves.firstWhere((l) => DateFormat('yyyy-MM-dd').format(l.date) == dateStr);
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info, color: Colors.orange, size: 20),
              const SizedBox(width: 8),
              Text(AppStrings.get('leave_title_label', _currentLang), style: TextStyle(color: txtColor, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 8),
          Text('${AppStrings.get('leave_type_label', _currentLang)}: ${leave.type}', style: TextStyle(color: subColor)),
          Text('${AppStrings.get('leave_reason_label', _currentLang)}: ${leave.reason}', style: TextStyle(color: subColor)),
        ],
      );
    } else if (status == 3) {
      content = Row(
        children: [
          const Icon(Icons.cancel, color: Colors.redAccent, size: 20),
          const SizedBox(width: 8),
          Text(AppStrings.get('no_attendance_absent', _currentLang), style: TextStyle(color: txtColor, fontWeight: FontWeight.bold)),
        ],
      );
    } else {
      content = Text(AppStrings.get('no_attendance_record', _currentLang), style: TextStyle(color: subColor));
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            DateFormat('EEEE, d MMMM yyyy', _currentLang == 'id' ? 'id_ID' : 'en_US').format(day),
            style: TextStyle(color: txtColor, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Divider(color: isDark ? Colors.white24 : Colors.black12, height: 1),
          const SizedBox(height: 12),
          content,
        ],
      ),
    );
  }
}
