import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ppkd_b6/main.dart' show MyApp;
import 'package:provider/provider.dart';

import '../layanan/layanan_api.dart';
import '../layanan/layanan_notifikasi.dart';
import '../layanan/layanan_penyimpanan_lokal.dart';
import '../layanan/pengurai_respon_api.dart';
import '../layanan/teks_aplikasi.dart';
import '../model/model_pengguna.dart';
import '../penyedia/penyedia_tema.dart';
import '../tema/tema_aplikasi.dart';
import 'layar_masuk.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onLanguageChanged;
  final String? languageCode;
  const ProfileScreen({super.key, this.onLanguageChanged, this.languageCode});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();
  late Future<UserModel> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _fetchProfile();
  }

  Future<UserModel> _fetchProfile() async {
    final response = await _apiService.getProfile();
    return UserModel.fromJson(ApiResponseParser.dataMap(response.data));
  }

  void _refreshProfile() {
    setState(() {
      _profileFuture = _fetchProfile();
    });
  }

  Future<void> _editProfile(UserModel currentUser) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: currentUser.name);
    final emailController = TextEditingController(text: currentUser.email);

    final lang = widget.languageCode ?? 'id';
    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.get('edit_profile', lang)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: AppStrings.get('name', lang),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? AppStrings.get('name_required', lang)
                    : null,
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: emailController,
                decoration: InputDecoration(
                  labelText: AppStrings.get('email', lang),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return AppStrings.get('email_required', lang);
                  }
                  if (!value.contains('@')) {
                    return AppStrings.get('email_invalid', lang);
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.get('cancel', lang)),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: Text(AppStrings.get('save', lang)),
          ),
        ],
      ),
    );

    if (shouldSave != true) return;

    try {
      await _apiService.updateProfile(
        name: nameController.text.trim(),
        email: emailController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.get('profile_updated', widget.languageCode ?? 'id'),
          ),
          backgroundColor: Colors.green,
        ),
      );
      _refreshProfile();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet<void>(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: Icon(Icons.photo_library_outlined),
                title: Text(
                  AppStrings.get('gallery', widget.languageCode ?? 'id'),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _updatePhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(Icons.camera_alt_outlined),
                title: Text(
                  AppStrings.get('camera', widget.languageCode ?? 'id'),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _updatePhoto(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updatePhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: source, imageQuality: 50);
      if (image == null) return;

      final bytes = await image.readAsBytes();
      final base64Image = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      await _apiService.updateProfilePhoto(base64Image: base64Image);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.get('photo_updated', widget.languageCode ?? 'id'),
          ),
          backgroundColor: Colors.green,
        ),
      );
      _refreshProfile();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _logout() async {
    final lang = widget.languageCode ?? 'id';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.get('logout', lang)),
        content: Text(AppStrings.get('logout_confirm', lang)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.get('cancel', lang)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: Text(AppStrings.get('yes_logout', lang)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    ApiService.token = null;
    await LocalStorageService.clearToken();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => LoginScreen(languageCode: lang)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red),
                  SizedBox(height: 12),
                  Text(snapshot.error.toString(), textAlign: TextAlign.center),
                  SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _refreshProfile,
                    icon: Icon(Icons.refresh),
                    label: Text(
                      AppStrings.get('retry', widget.languageCode ?? 'id'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return Center(
            child: Text(AppStrings.get('no_data', widget.languageCode ?? 'id')),
          );
        }

        return ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            40,
            16,
            200 + MediaQuery.of(context).padding.bottom,
          ),
          children: [
            _ProfileHeader(
              user: user,
              onEditPhoto: _showImageSourceDialog,
              onLanguageChanged: widget.onLanguageChanged,
            ),
            SizedBox(height: 16),
            _ProfileCard(
              user: user,
              onEditProfile: () => _editProfile(user),
              lang: widget.languageCode ?? 'id',
            ),
            SizedBox(height: 16),
            _SettingsCard(
              user: user,
              onLanguageChanged: widget.onLanguageChanged ?? () {},
              lang: widget.languageCode ?? 'id',
            ),
            SizedBox(height: 16),
            _ThemeCard(lang: widget.languageCode ?? 'id'),
            SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _logout,
                icon: Icon(Icons.logout, color: Colors.white),
                label: Text(
                  AppStrings.get('logout', widget.languageCode ?? 'id'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileHeader extends StatefulWidget {
  const _ProfileHeader({
    required this.user,
    required this.onEditPhoto,
    this.onLanguageChanged,
  });

  final UserModel user;
  final VoidCallback onEditPhoto;
  final VoidCallback? onLanguageChanged;

  @override
  State<_ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<_ProfileHeader> {
  String _currentLang = 'id';
  bool _notificationEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final lang = await LocalStorageService.getLanguage();
    final notif = await LocalStorageService.getNotificationEnabled();
    if (mounted) {
      setState(() {
        _currentLang = lang;
        _notificationEnabled = notif;
      });
    }
  }

  Future<void> _changeLanguage(String next) async {
    await LocalStorageService.saveLanguage(next);
    setState(() => _currentLang = next);
    // Update locale MaterialApp agar kalender & dialog ikut bahasa baru
    if (mounted) {
      MyApp.setLocale(context, Locale(next));
    }
    widget.onLanguageChanged?.call();
  }

  Future<void> _toggleNotification() async {
    final newVal = !_notificationEnabled;
    setState(() => _notificationEnabled = newVal);
    await LocalStorageService.saveNotificationEnabled(newVal);

    // Tampilkan SnackBar SEGERA sebelum proses berat
    if (!mounted) return;
    final msg =
        (newVal ? '🔔 ' : '🔕 ') +
        AppStrings.get(newVal ? 'notif_on' : 'notif_off', _currentLang);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: newVal
            ? Colors.green.shade700
            : Colors.orange.shade700,
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: EdgeInsets.all(16),
      ),
    );

    // Jadwalkan/batalkan notifikasi di background (tidak menunggu/awaited)
    final svc = NotificationService();
    svc.init().then((_) {
      if (newVal) {
        svc.scheduleDailyReminders();
      } else {
        svc.cancelAllNotifications();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : Color(0xFF475569);
    final badgeBg = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.black.withValues(alpha: 0.07);
    final badgeBorder = isDark
        ? Colors.white.withValues(alpha: 0.35)
        : Colors.black.withValues(alpha: 0.12);

    return Column(
      children: [
        // HEADER ROW
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: Icon(
                _notificationEnabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_outlined,
                color: txtColor,
              ),
              onPressed: () {
                // Keep the notification toggle logic for now if there is no settings page,
                // or open a settings modal if one exists.
                // The user specifically asked to revert the icon to gear.
                _toggleNotification();
              },
            ),
            Text(
              AppStrings.get('profile', _currentLang),
              style: TextStyle(
                color: txtColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: badgeBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _currentLang,
                  isDense: true,
                  icon: Icon(Icons.arrow_drop_down, color: txtColor, size: 16),
                  dropdownColor: isDark ? Color(0xFF1E293B) : Colors.white,
                  style: TextStyle(
                    color: txtColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      _changeLanguage(newValue);
                    }
                  },
                  items: [
                    DropdownMenuItem(value: 'id', child: Text('ID')),
                    DropdownMenuItem(value: 'en', child: Text('EN')),
                  ],
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        // AVATAR SECTION
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.3)
                        : Color(0xFF475569).withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 56,
                  backgroundColor: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Color(
                          0xFF64748B,
                        ), // Slate 500 for better contrast with white pixel art
                  backgroundImage: _profileImage(widget.user.profilePhoto),
                  child:
                      widget.user.profilePhoto == null ||
                          widget.user.profilePhoto!.isEmpty
                      ? Icon(
                          Icons.person,
                          size: 56,
                          color: isDark ? txtColor : Colors.white,
                        )
                      : null,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: widget.onEditPhoto,
                  child: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.2)
                          : Color(0xFF475569).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.4)
                            : Color(0xFF475569).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Icon(Icons.camera_alt, color: txtColor, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.user.name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
            color: txtColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.user.email,
          textAlign: TextAlign.center,
          style: TextStyle(color: subColor),
        ),
      ],
    );
  }

  ImageProvider? _profileImage(String? value) {
    if (value == null || value.isEmpty) return null;
    if (value.startsWith('data:image')) {
      return MemoryImage(base64Decode(value.split(',').last));
    }
    if (value.startsWith('http')) return NetworkImage(value);
    final path = value.startsWith('/') ? value.substring(1) : value;
    return NetworkImage('${ApiService.baseWebUrl}/$path');
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.user,
    required this.onEditProfile,
    required this.lang,
  });

  final UserModel user;
  final VoidCallback onEditProfile;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : Color(0xFF475569);
    final dividerColor = isDark ? Colors.white24 : Colors.black12;

    return GlassCard(
      child: Column(
        children: [
          ListTile(
            dense: true,
            visualDensity: VisualDensity(vertical: -2),
            leading: Icon(Icons.person_outline, color: subColor, size: 20),
            title: Text(
              AppStrings.get('name', lang),
              style: TextStyle(color: subColor, fontSize: 11),
            ),
            subtitle: Text(
              user.name,
              style: TextStyle(
                color: txtColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: IconButton(
              constraints: BoxConstraints(),
              padding: EdgeInsets.zero,
              tooltip: AppStrings.get('edit_profile', lang),
              onPressed: onEditProfile,
              icon: Icon(Icons.edit_outlined, color: txtColor, size: 16),
            ),
          ),
          Divider(height: 1, color: dividerColor),
          ListTile(
            dense: true,
            visualDensity: VisualDensity(vertical: -2),
            leading: Icon(Icons.email_outlined, color: subColor, size: 20),
            title: Text(
              AppStrings.get('email', lang),
              style: TextStyle(color: subColor, fontSize: 11),
            ),
            subtitle: Text(
              user.email,
              style: TextStyle(
                color: txtColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (user.batch != null) ...[
            Divider(height: 1, color: dividerColor),
            ListTile(
              dense: true,
              visualDensity: VisualDensity(vertical: -2),
              leading: Icon(Icons.groups_outlined, color: subColor, size: 20),
              title: Text(
                AppStrings.get('batch', lang),
                style: TextStyle(color: subColor, fontSize: 11),
              ),
              subtitle: Text(
                user.batch!,
                style: TextStyle(
                  color: txtColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (user.training != null) ...[
            Divider(height: 1, color: dividerColor),
            ListTile(
              dense: true,
              visualDensity: VisualDensity(vertical: -2),
              leading: Icon(Icons.school_outlined, color: subColor, size: 20),
              title: Text(
                AppStrings.get('training', lang),
                style: TextStyle(color: subColor, fontSize: 11),
              ),
              subtitle: Text(
                user.training!,
                style: TextStyle(
                  color: txtColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final String lang;
  const _ThemeCard({required this.lang});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : Color(0xFF475569);

    return GlassCard(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.dark_mode_outlined, color: subColor, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppStrings.get('dark_mode', lang),
                  style: TextStyle(
                    color: txtColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  AppStrings.get('dark_mode_desc', lang),
                  style: TextStyle(color: subColor, fontSize: 11),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: provider.isDarkMode,
              onChanged: provider.setDarkMode,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatefulWidget {
  const _SettingsCard({
    required this.user,
    required this.onLanguageChanged,
    required this.lang,
  });
  final UserModel user;
  final VoidCallback onLanguageChanged;
  final String lang;

  @override
  State<_SettingsCard> createState() => _SettingsCardState();
}

class _SettingsCardState extends State<_SettingsCard> {
  void _showForgotPasswordDialog() {
    final formKey = GlobalKey<FormState>();
    final emailController = TextEditingController(text: widget.user.email);
    final otpController = TextEditingController();
    final newPasswordController = TextEditingController();
    bool isSubmitting = false;
    bool isOtpSent = false;
    bool obscureNew = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
            final subColor = isDark ? Colors.white70 : Color(0xFF475569);

            return AlertDialog(
              backgroundColor: isDark ? Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                AppStrings.get('forgot_password', widget.lang),
                style: TextStyle(color: txtColor, fontWeight: FontWeight.bold),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isOtpSent) ...[
                      Text(
                        AppStrings.get('send_otp_desc', widget.lang),
                        style: TextStyle(color: subColor, fontSize: 13),
                      ),
                      SizedBox(height: 16),
                      TextFormField(
                        controller: emailController,
                        style: TextStyle(color: txtColor),
                        decoration: InputDecoration(
                          labelText: 'Email',
                          labelStyle: TextStyle(color: subColor),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? AppStrings.get(
                                'email_required_forgot',
                                widget.lang,
                              )
                            : null,
                      ),
                    ] else ...[
                      Text(
                        AppStrings.get('enter_otp_desc', widget.lang),
                        style: TextStyle(color: subColor, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: otpController,
                        style: TextStyle(color: txtColor),
                        decoration: InputDecoration(
                          labelText: 'OTP',
                          labelStyle: TextStyle(color: subColor),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? AppStrings.get('otp_required', widget.lang)
                            : null,
                      ),
                      SizedBox(height: 12),
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: obscureNew,
                        style: TextStyle(color: txtColor),
                        decoration: InputDecoration(
                          labelText: AppStrings.get(
                            'new_password',
                            widget.lang,
                          ),
                          labelStyle: TextStyle(color: subColor),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: subColor,
                            ),
                            onPressed: () =>
                                setDialogState(() => obscureNew = !obscureNew),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return AppStrings.get(
                              'new_password_required',
                              widget.lang,
                            );
                          }
                          if (v.length < 6) {
                            return AppStrings.get(
                              'new_password_min',
                              widget.lang,
                            );
                          }
                          return null;
                        },
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(context),
                  child: Text(
                    AppStrings.get('cancel', widget.lang),
                    style: TextStyle(color: subColor),
                  ),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSubmitting = true);

                          try {
                            if (!isOtpSent) {
                              await ApiService().forgotPassword(
                                emailController.text,
                              );
                              setDialogState(() {
                                isSubmitting = false;
                                isOtpSent = true;
                              });
                            } else {
                              await ApiService().resetPassword(
                                email: emailController.text,
                                otp: otpController.text,
                                newPassword: newPasswordController.text,
                              );
                              if (!context.mounted) return;
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    AppStrings.get(
                                      'password_changed_success',
                                      widget.lang,
                                    ),
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSubmitting = false);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(e.toString()),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  child: isSubmitting
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          !isOtpSent
                              ? AppStrings.get('send_otp', widget.lang)
                              : AppStrings.get('save', widget.lang),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : Color(0xFF475569);

    final title = AppStrings.get('forgot_password', widget.lang);
    final subtitle = AppStrings.get('forgot_password_desc', widget.lang);

    return GlassCard(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: InkWell(
        onTap: _showForgotPasswordDialog,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            Icon(Icons.lock_outline, color: subColor, size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: txtColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: subColor, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: subColor, size: 20),
          ],
        ),
      ),
    );
  }
}
