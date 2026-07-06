import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../layanan/layanan_api.dart';
import '../layanan/layanan_izin.dart';
import '../layanan/teks_aplikasi.dart';
import '../model/model_pengajuan_izin.dart';
import '../tema/tema_aplikasi.dart';

class LeaveScreen extends StatefulWidget {
  final String? languageCode;
  const LeaveScreen({super.key, this.languageCode});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  String? _loadError;
  List<LeaveRequest> _leaves = [];

  String _currentLang = 'id';

  @override
  void initState() {
    super.initState();
    if (widget.languageCode != null) {
      _currentLang = widget.languageCode!;
    }
    _loadLeaves();
  }

  @override
  void didUpdateWidget(LeaveScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.languageCode != null && widget.languageCode != _currentLang) {
      setState(() {
        _currentLang = widget.languageCode!;
      });
    }
  }

  Future<void> _loadLeaves() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final leaves = await LeaveService.getAll();
      if (mounted) {
        setState(() {
          // Sort leaves by date descending
          leaves.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          _leaves = leaves;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _showLeaveBottomSheet(BuildContext context) {
    String selectedType = 'Sakit';
    DateTime? startDate;
    DateTime? endDate;
    final reasonController = TextEditingController();
    int charCount = 0;
    bool isSubmittingLeave = false;
    XFile? pickedDocument;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      barrierColor: Colors.black.withValues(
        alpha: 0.2,
      ), // Make scrim lighter for better glass effect
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
            final subColor = isDark ? Colors.white70 : Color(0xFF475569);
            final dropdownBg = isDark ? const Color(0xFF1E293B) : Colors.white;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: GlassCard(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.get('leave_title', _currentLang),
                          style: TextStyle(
                            color: txtColor,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: subColor),
                          onPressed: () => Navigator.pop(context),
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      dropdownColor: dropdownBg,
                      style: TextStyle(color: txtColor),
                      decoration: GlassInput.decoration(
                        AppStrings.get('leave_type', _currentLang),
                        context: context,
                      ),
                      items: ['Sakit', 'Izin', 'Cuti'].map((type) {
                        final typeKey = type == 'Sakit'
                            ? 'leave_type_sick'
                            : type == 'Izin'
                            ? 'leave_type_permit'
                            : 'leave_type_annual';
                        return DropdownMenuItem(
                          value: type,
                          child: Text(
                            AppStrings.get(typeKey, _currentLang),
                            style: TextStyle(color: txtColor),
                          ),
                        );
                      }).toList(),
                      onChanged: isSubmittingLeave
                          ? null
                          : (val) {
                              if (val != null) {
                                setSheetState(() => selectedType = val);
                              }
                            },
                    ),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: isSubmittingLeave
                                ? null
                                : () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: startDate ?? DateTime.now(),
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(2100),
                                      builder: (context, child) {
                                        return Theme(
                                          data: ThemeData.dark().copyWith(
                                            colorScheme: ColorScheme.dark(
                                              primary: Color(0xFF6366F1),
                                              surface: Color(0xFF1E293B),
                                              onSurface: Colors.white,
                                            ),
                                            dialogTheme: DialogThemeData(
                                              backgroundColor: Color(
                                                0xFF1E293B,
                                              ),
                                            ),
                                          ),
                                          child: child!,
                                        );
                                      },
                                    );
                                    if (picked != null) {
                                      setSheetState(() {
                                        startDate = picked;
                                        if (endDate != null &&
                                            endDate!.isBefore(startDate!)) {
                                          endDate = null;
                                        }
                                      });
                                    }
                                  },
                            child: InputDecorator(
                              decoration: GlassInput.decoration(
                                AppStrings.get('from_date', _currentLang),
                                context: context,
                              ),
                              child: Text(
                                startDate != null
                                    ? DateFormat(
                                        'dd MMM yyyy',
                                      ).format(startDate!)
                                    : AppStrings.get(
                                        'select_placeholder',
                                        _currentLang,
                                      ),
                                style: TextStyle(
                                  color: startDate != null
                                      ? txtColor
                                      : subColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: (isSubmittingLeave || startDate == null)
                                ? null
                                : () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: endDate ?? startDate!,
                                      firstDate: startDate!,
                                      lastDate: DateTime(2100),
                                      builder: (context, child) {
                                        return Theme(
                                          data: ThemeData.dark().copyWith(
                                            colorScheme: ColorScheme.dark(
                                              primary: Color(0xFF6366F1),
                                              surface: Color(0xFF1E293B),
                                              onSurface: Colors.white,
                                            ),
                                            dialogTheme: DialogThemeData(
                                              backgroundColor: Color(
                                                0xFF1E293B,
                                              ),
                                            ),
                                          ),
                                          child: child!,
                                        );
                                      },
                                    );
                                    if (picked != null) {
                                      setSheetState(() => endDate = picked);
                                    }
                                  },
                            child: InputDecorator(
                              decoration: GlassInput.decoration(
                                AppStrings.get('to_date', _currentLang),
                                context: context,
                              ),
                              child: Text(
                                endDate != null
                                    ? DateFormat('dd MMM yyyy').format(endDate!)
                                    : AppStrings.get(
                                        'select_placeholder',
                                        _currentLang,
                                      ),
                                style: TextStyle(
                                  color: endDate != null ? txtColor : subColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: reasonController,
                      enabled: !isSubmittingLeave,
                      style: TextStyle(color: txtColor),
                      maxLines: 3,
                      maxLength: 200,
                      onChanged: (val) {
                        setSheetState(() => charCount = val.length);
                      },
                      decoration:
                          GlassInput.decoration(
                            AppStrings.get('leave_reason', _currentLang),
                            context: context,
                          ).copyWith(
                            counterText: '$charCount/200',
                            counterStyle: TextStyle(
                              color: subColor,
                              fontSize: 11,
                            ),
                          ),
                    ),
                    SizedBox(height: 12),
                    pickedDocument == null
                        ? ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.add_a_photo_outlined,
                              color: subColor,
                            ),
                            title: Text(
                              AppStrings.get('leave_upload', _currentLang),
                              style: TextStyle(color: txtColor, fontSize: 13),
                            ),
                            onTap: isSubmittingLeave
                                ? null
                                : () async {
                                    final picker = ImagePicker();
                                    final source =
                                        await showModalBottomSheet<ImageSource>(
                                          context: context,
                                          builder: (context) => SafeArea(
                                            child: Wrap(
                                              children: [
                                                ListTile(
                                                  leading: Icon(
                                                    Icons.photo_library,
                                                  ),
                                                  title: Text(
                                                    AppStrings.get(
                                                      'gallery',
                                                      widget.languageCode ??
                                                          'id',
                                                    ),
                                                  ),
                                                  onTap: () => Navigator.pop(
                                                    context,
                                                    ImageSource.gallery,
                                                  ),
                                                ),
                                                ListTile(
                                                  leading: Icon(
                                                    Icons.camera_alt,
                                                  ),
                                                  title: Text(
                                                    AppStrings.get(
                                                      'camera',
                                                      widget.languageCode ??
                                                          'id',
                                                    ),
                                                  ),
                                                  onTap: () => Navigator.pop(
                                                    context,
                                                    ImageSource.camera,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                    if (source != null) {
                                      final image = await picker.pickImage(
                                        source: source,
                                        imageQuality: 50,
                                      );
                                      if (image != null) {
                                        setSheetState(
                                          () => pickedDocument = image,
                                        );
                                      }
                                    }
                                  },
                          )
                        : Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white10
                                  : Colors.black.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.insert_drive_file,
                                  color: subColor,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    pickedDocument!.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: txtColor,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.close,
                                    size: 20,
                                    color: Colors.redAccent,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: BoxConstraints(),
                                  onPressed: () {
                                    setSheetState(() => pickedDocument = null);
                                  },
                                ),
                              ],
                            ),
                          ),
                    SizedBox(height: 20),
                    if (isSubmittingLeave)
                      Center(
                        child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(color: txtColor),
                        ),
                      )
                    else
                      GlassPrimaryButton(
                        label: AppStrings.get('leave_submit', _currentLang),
                        onPressed: () async {
                          final reasonText = reasonController.text.trim();
                          if (reasonText.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppStrings.get(
                                    'leave_reason_required',
                                    widget.languageCode ?? 'id',
                                  ),
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          if (startDate == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppStrings.get(
                                    'start_date_required',
                                    _currentLang,
                                  ),
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          setSheetState(() => isSubmittingLeave = true);

                          final requestDateStr = DateFormat(
                            'yyyy-MM-dd',
                          ).format(startDate!);
                          final endDateStr = endDate != null
                              ? DateFormat('yyyy-MM-dd').format(endDate!)
                              : null;
                          final reasonWithPrefix =
                              '[$selectedType] $reasonText';

                          bool synced = false;
                          String snackBarMsg = '';
                          Color snackBarColor = Colors.green;

                          try {
                            await _apiService.submitLeave(
                              date: requestDateStr,
                              reason: reasonWithPrefix,
                              endDate: endDateStr,
                              type: selectedType,
                            );
                            synced = true;
                            snackBarMsg =
                                AppStrings.get(
                                  'leave_success_sync',
                                  _currentLang,
                                ).replaceAll(
                                  '%s',
                                  AppStrings.get(
                                    selectedType == 'Sakit'
                                        ? 'leave_type_sick'
                                        : selectedType == 'Izin'
                                        ? 'leave_type_permit'
                                        : 'leave_type_annual',
                                    _currentLang,
                                  ),
                                );
                          } catch (e) {
                            synced = false;
                            snackBarMsg =
                                AppStrings.get(
                                  'leave_success_offline',
                                  _currentLang,
                                ).replaceAll(
                                  '%s',
                                  AppStrings.get(
                                    selectedType == 'Sakit'
                                        ? 'leave_type_sick'
                                        : selectedType == 'Izin'
                                        ? 'leave_type_permit'
                                        : 'leave_type_annual',
                                    _currentLang,
                                  ),
                                );
                            snackBarColor = Colors.orange;
                          }

                          String? base64Document;
                          if (pickedDocument != null) {
                            final bytes = await pickedDocument!.readAsBytes();
                            base64Document =
                                'data:image/jpeg;base64,${base64Encode(bytes)}';
                          }

                          final request = LeaveRequest(
                            id: DateTime.now().millisecondsSinceEpoch
                                .toString(),
                            type: selectedType,
                            date: startDate!,
                            dateTo: endDate,
                            reason: reasonText,
                            createdAt: DateTime.now(),
                            isSynced: synced,
                            documentPhoto: base64Document,
                            status: 'Pending',
                          );

                          await LeaveService.add(request);
                          if (!context.mounted) return;

                          final messenger = ScaffoldMessenger.of(context);
                          Navigator.pop(context);

                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(snackBarMsg),
                              backgroundColor: snackBarColor,
                            ),
                          );
                          _loadLeaves();
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _deleteLeave(LeaveRequest leave) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          AppStrings.get('delete_leave_title', widget.languageCode ?? 'id'),
        ),
        content: Text(
          '${AppStrings.get('delete_leave_confirm', widget.languageCode ?? 'id')} ${DateFormat('dd MMM yyyy').format(leave.date)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.get('cancel', widget.languageCode ?? 'id')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppStrings.get('delete', widget.languageCode ?? 'id')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await LeaveService.delete(leave.id);
    _loadLeaves();
  }

  void _showImageDialog(BuildContext context, String base64Image) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.black,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                backgroundColor: Colors.black,
                elevation: 0,
                title: Text(
                  AppStrings.get('view_doc', widget.languageCode ?? 'id'),
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                leading: IconButton(
                  icon: Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              InteractiveViewer(
                child: Image.memory(
                  base64Decode(base64Image.split(',').last),
                  fit: BoxFit.contain,
                ),
              ),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : Color(0xFF475569);
    final iconColor = isDark ? Colors.white70 : Color(0xFF475569);

    return GlassBackground(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, kToolbarHeight + 16, 16, 8),
            child: GlassCard(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.get('leave_title', _currentLang),
                    style: TextStyle(
                      color: txtColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 12),
                  Text(
                    AppStrings.get('leave_description', _currentLang),
                    style: TextStyle(color: subColor, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  GlassPrimaryButton(
                    label: AppStrings.get('create_request', _currentLang),
                    icon: Icons.add,
                    onPressed: () => _showLeaveBottomSheet(context),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                AppStrings.get('history_title', _currentLang),
                style: TextStyle(
                  color: txtColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _loadError != null
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Colors.redAccent,
                          ),
                          SizedBox(height: 12),
                          Text(
                            _loadError!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: subColor, fontSize: 13),
                          ),
                          SizedBox(height: 16),
                          GlassPrimaryButton(
                            label: AppStrings.get('retry', _currentLang),
                            icon: Icons.refresh,
                            onPressed: _loadLeaves,
                          ),
                        ],
                      ),
                    ),
                  )
                : _leaves.isEmpty
                ? Center(
                    child: Text(
                      AppStrings.get('no_data', _currentLang),
                      style: TextStyle(color: subColor),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadLeaves,
                    child: ListView.builder(
                      padding: EdgeInsets.only(
                        bottom: 100,
                        left: 16,
                        right: 16,
                      ),
                      itemCount: _leaves.length,
                      itemBuilder: (context, index) {
                        final leave = _leaves[index];
                        final color = leave.type.toLowerCase() == 'sakit'
                            ? Colors.orange
                            : leave.type.toLowerCase() == 'cuti'
                            ? Colors.blue
                            : Colors.green;

                        return Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: GlassCard(
                            padding: EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.description_outlined,
                                    color: color,
                                    size: 20,
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                leave.type,
                                                style: TextStyle(
                                                  color: txtColor,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      (leave.status ==
                                                                  'Disetujui'
                                                              ? Colors.green
                                                              : leave.status ==
                                                                    'Ditolak'
                                                              ? Colors.redAccent
                                                              : Colors.orange)
                                                          .withValues(
                                                            alpha: 0.15,
                                                          ),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  leave.status,
                                                  style: TextStyle(
                                                    color:
                                                        leave.status ==
                                                            'Disetujui'
                                                        ? Colors.green
                                                        : leave.status ==
                                                              'Ditolak'
                                                        ? Colors.redAccent
                                                        : Colors.orange,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            leave.dateTo != null
                                                ? '${DateFormat('dd MMM').format(leave.date)} - ${DateFormat('dd MMM yy').format(leave.dateTo!)}'
                                                : DateFormat(
                                                    'dd MMM yyyy',
                                                  ).format(leave.date),
                                            style: TextStyle(
                                              color: subColor,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        leave.reason,
                                        style: TextStyle(
                                          color: subColor,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (leave.documentPhoto != null) ...[
                                        SizedBox(height: 8),
                                        GestureDetector(
                                          onTap: () {
                                            _showImageDialog(
                                              context,
                                              leave.documentPhoto!,
                                            );
                                          },
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? Colors.white.withValues(
                                                      alpha: 0.08,
                                                    )
                                                  : Colors.black.withValues(
                                                      alpha: 0.05,
                                                    ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: isDark
                                                    ? Colors.white.withValues(
                                                        alpha: 0.15,
                                                      )
                                                    : Colors.black.withValues(
                                                        alpha: 0.1,
                                                      ),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.image,
                                                  size: 14,
                                                  color: iconColor,
                                                ),
                                                SizedBox(width: 6),
                                                Text(
                                                  AppStrings.get(
                                                    'view_doc',
                                                    _currentLang,
                                                  ),
                                                  style: TextStyle(
                                                    color: txtColor,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                      SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(
                                            leave.isSynced
                                                ? Icons.cloud_done
                                                : Icons.cloud_off,
                                            size: 14,
                                            color: leave.isSynced
                                                ? Colors.greenAccent
                                                : Colors.orangeAccent,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            leave.isSynced
                                                ? 'Tersinkronisasi'
                                                : 'Offline (Menunggu Sinkronisasi)',
                                            style: TextStyle(
                                              color: leave.isSynced
                                                  ? Colors.greenAccent
                                                  : Colors.orangeAccent,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _deleteLeave(leave),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
                                    size: 20,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: BoxConstraints(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
