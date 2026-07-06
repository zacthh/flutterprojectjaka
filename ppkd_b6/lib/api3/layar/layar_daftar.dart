import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../layanan/layanan_api.dart';
import '../layanan/layanan_penyimpanan_lokal.dart';
import '../layanan/pengurai_respon_api.dart';
import '../layanan/teks_aplikasi.dart';
import '../model/model_angkatan.dart';
import '../model/model_pelatihan.dart';
import '../tema/tema_aplikasi.dart';
import 'layar_masuk.dart';
import 'layar_utama.dart';

class RegisterScreen extends StatefulWidget {
  final String languageCode;
  const RegisterScreen({super.key, this.languageCode = 'id'});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _jenisKelamin;
  bool _isLoading = false;
  bool _obscurePassword = true;
  // Dropdown state
  List<BatchModel> _batches = [];
  List<TrainingModel> _trainings = [];
  int? _selectedBatchId;
  int? _selectedTrainingId;
  bool _loadingDropdowns = true;

  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _fetchDropdownData();
  }

  Future<void> _fetchDropdownData() async {
    try {
      final batchRes = await _apiService.getBatches();
      final trainingRes = await _apiService.getTrainings();
      if (!mounted) return;
      setState(() {
        _batches = ApiResponseParser.dataList(
          batchRes.data,
        ).map((j) => BatchModel.fromJson(j)).toList();
        _trainings = ApiResponseParser.dataList(
          trainingRes.data,
        ).map((j) => TrainingModel.fromJson(j)).toList();
        _loadingDropdowns = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loadingDropdowns = false);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await _apiService.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _passwordController.text,
        jenisKelamin: _jenisKelamin ?? '',
        batchId: (_selectedBatchId ?? 0).toString(),
        trainingId: (_selectedTrainingId ?? 0).toString(),
      );

      if (!mounted) return;
      final token = ApiResponseParser.token(response.data);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            token == null
                ? AppStrings.get('register_success_login', widget.languageCode)
                : AppStrings.get('register_success', widget.languageCode),
          ),
          backgroundColor: Colors.green,
        ),
      );

      if (token != null && token.isNotEmpty) {
        ApiService.token = token;
        await LocalStorageService.saveToken(token);
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => LoginScreen(languageCode: widget.languageCode),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // _inputDecoration removed

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : Color(0xFF475569);
    final lang = widget.languageCode;

    final bgColors = isDark
        ? [Color(0xFF1E3A8A), Color(0xFF020617)]
        : [Color(0xFFEFF6FF), Color(0xFFBFDBFE)];

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topLeft,
            radius: 1.5,
            colors: bgColors,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: GlassCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AppStrings.get('register_title', lang),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: txtColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      AppStrings.get('register_sub', lang),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: subColor),
                    ),
                    SizedBox(height: 32),
                    TextFormField(
                      controller: _nameController,
                      style: TextStyle(color: txtColor),
                      decoration: GlassInput.decoration(
                        AppStrings.get('fullname', lang),
                        context: context,
                        prefixIcon: Icon(Icons.person, color: subColor),
                      ),
                      validator: (value) => (value == null || value.isEmpty)
                          ? AppStrings.get('name_required', lang)
                          : null,
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      style: TextStyle(color: txtColor),
                      decoration: GlassInput.decoration(
                        AppStrings.get('email', lang),
                        context: context,
                        prefixIcon: Icon(Icons.email, color: subColor),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return AppStrings.get('email_required', lang);
                        }
                        if (!value.contains('@')) {
                          return (lang == 'id'
                              ? 'Format email tidak valid'
                              : 'Invalid email format');
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      style: TextStyle(color: txtColor),
                      decoration: GlassInput.decoration(
                        AppStrings.get('password', lang),
                        context: context,
                        prefixIcon: Icon(Icons.lock, color: subColor),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: subColor,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                        ),
                      ),
                      obscureText: _obscurePassword,
                      validator: (value) => (value == null || value.length < 6)
                          ? AppStrings.get('new_password_min', lang)
                          : null,
                    ),
                    SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _jenisKelamin,
                      hint: Text(
                        '${AppStrings.get('select_placeholder', lang)} ${AppStrings.get('gender', lang).toLowerCase()}',
                        style: TextStyle(color: subColor),
                      ),
                      validator: (value) => (value == null || value.isEmpty)
                          ? AppStrings.get('gender_required', lang)
                          : null,
                      dropdownColor: isDark
                          ? AppTheme.primaryDark.withValues(alpha: 0.9)
                          : Colors.white,
                      style: TextStyle(color: txtColor),
                      iconEnabledColor: txtColor,
                      decoration: GlassInput.decoration(
                        AppStrings.get('gender', lang),
                        context: context,
                        prefixIcon: Icon(Icons.people, color: subColor),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'L',
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : Colors.black.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.2)
                                    : Colors.black.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Text(
                              AppStrings.get('male', lang),
                              style: TextStyle(color: txtColor),
                            ),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'P',
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : Colors.black.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.2)
                                    : Colors.black.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Text(
                              AppStrings.get('female', lang),
                              style: TextStyle(color: txtColor),
                            ),
                          ),
                        ),
                      ],
                      selectedItemBuilder: (BuildContext context) {
                        return [
                          Text(
                            AppStrings.get('male', lang),
                            style: TextStyle(color: txtColor),
                          ),
                          Text(
                            AppStrings.get('female', lang),
                            style: TextStyle(color: txtColor),
                          ),
                        ];
                      },
                      onChanged: (value) =>
                          setState(() => _jenisKelamin = value!),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _selectedBatchId,
                      dropdownColor: isDark
                          ? AppTheme.primaryDark.withValues(alpha: 0.9)
                          : Colors.white,
                      style: TextStyle(color: txtColor),
                      iconEnabledColor: txtColor,
                      decoration: GlassInput.decoration(
                        AppStrings.get('batch', lang),
                        context: context,
                        prefixIcon: Icon(Icons.group, color: subColor),
                      ),
                      hint: Text(
                        _loadingDropdowns
                            ? 'Memuat data...'
                            : 'Pilih ${AppStrings.get('batch', lang)}',
                        style: TextStyle(color: subColor),
                      ),
                      items: _loadingDropdowns
                          ? null
                          : _batches
                                .map(
                                  (b) => DropdownMenuItem(
                                    value: b.id,
                                    child: Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.1,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.04,
                                              ),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isDark
                                              ? Colors.white.withValues(
                                                  alpha: 0.2,
                                                )
                                              : Colors.black.withValues(
                                                  alpha: 0.08,
                                                ),
                                        ),
                                      ),
                                      child: Text(
                                        b.name,
                                        style: TextStyle(color: txtColor),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                      selectedItemBuilder: (BuildContext context) {
                        return _batches.map<Widget>((b) {
                          return Text(
                            b.name,
                            style: TextStyle(color: txtColor),
                          );
                        }).toList();
                      },
                      onChanged: _loadingDropdowns
                          ? null
                          : (v) => setState(() => _selectedBatchId = v),
                      validator: (v) => v == null
                          ? AppStrings.get('batch_required', lang)
                          : null,
                    ),
                    SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _selectedTrainingId,
                      dropdownColor: isDark
                          ? AppTheme.primaryDark.withValues(alpha: 0.9)
                          : Colors.white,
                      style: TextStyle(color: txtColor),
                      iconEnabledColor: txtColor,
                      decoration: GlassInput.decoration(
                        AppStrings.get('training', lang),
                        context: context,
                        prefixIcon: Icon(Icons.school, color: subColor),
                      ),
                      hint: Text(
                        _loadingDropdowns
                            ? 'Memuat data...'
                            : 'Pilih ${AppStrings.get('training', lang)}',
                        style: TextStyle(color: subColor),
                      ),
                      items: _loadingDropdowns
                          ? null
                          : _trainings
                                .map(
                                  (t) => DropdownMenuItem(
                                    value: t.id,
                                    child: Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.1,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.04,
                                              ),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isDark
                                              ? Colors.white.withValues(
                                                  alpha: 0.2,
                                                )
                                              : Colors.black.withValues(
                                                  alpha: 0.08,
                                                ),
                                        ),
                                      ),
                                      child: Text(
                                        t.title,
                                        style: TextStyle(color: txtColor),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                      selectedItemBuilder: (BuildContext context) {
                        return _trainings.map<Widget>((t) {
                          return Text(
                            t.title,
                            style: TextStyle(color: txtColor),
                            overflow: TextOverflow.ellipsis,
                          );
                        }).toList();
                      },
                      onChanged: _loadingDropdowns
                          ? null
                          : (v) => setState(() => _selectedTrainingId = v),
                      validator: (v) => v == null
                          ? AppStrings.get('training_required', lang)
                          : null,
                    ),
                    SizedBox(height: 40),
                    _isLoading
                        ? Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                txtColor,
                              ),
                            ),
                          )
                        : GlassPrimaryButton(
                            label: AppStrings.get('register_now', lang),
                            onPressed: _handleRegister,
                          ),
                    SizedBox(height: 24),
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        text: AppStrings.get('have_account_prefix', lang),
                        style: TextStyle(
                          color: subColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          TextSpan(
                            text: AppStrings.get('have_account_action', lang),
                            style: TextStyle(
                              color: Color(0xFF3B82F6), // blue accent
                              fontWeight: FontWeight.bold,
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        LoginScreen(languageCode: lang),
                                  ),
                                );
                              },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
