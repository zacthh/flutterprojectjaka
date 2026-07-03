import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../models/batch_model.dart';
import '../models/training_model.dart';
import '../services/api_response_parser.dart';
import '../services/api_services.dart';
import '../services/app_strings.dart';
import '../services/local_storage_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'login_screen.dart';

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
          MaterialPageRoute(builder: (_) => const HomeScreen()),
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
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final lang = widget.languageCode;

    final bgColors = isDark
        ? const [Color(0xFF1E3A8A), Color(0xFF020617)]
        : const [Color(0xFFEFF6FF), Color(0xFFBFDBFE)];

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
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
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
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.get('register_sub', lang),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: subColor),
                    ),
                    const SizedBox(height: 32),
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
                    const SizedBox(height: 16),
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
                    const SizedBox(height: 16),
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
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _jenisKelamin,
                      hint: Text(
                        '${AppStrings.get('select_placeholder', lang)} jenis kelamin',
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
                            padding: const EdgeInsets.symmetric(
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
                            padding: const EdgeInsets.symmetric(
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
                          Text(AppStrings.get('male', lang), style: TextStyle(color: txtColor)),
                          Text(AppStrings.get('female', lang), style: TextStyle(color: txtColor)),
                        ];
                      },
                      onChanged: (value) =>
                          setState(() => _jenisKelamin = value!),
                    ),
                    const SizedBox(height: 16),
                    if (_loadingDropdowns) ...[
                      DropdownButtonFormField<String>(
                        items: const [],
                        onChanged: null,
                        decoration: GlassInput.decoration(
                          AppStrings.get('batch', lang),
                          context: context,
                          prefixIcon: Icon(Icons.group, color: subColor),
                        ),
                        hint: Shimmer.fromColors(
                          baseColor: subColor.withValues(alpha: 0.3),
                          highlightColor: subColor.withValues(alpha: 0.1),
                          child: Container(
                            height: 16,
                            width: 120,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        items: const [],
                        onChanged: null,
                        decoration: GlassInput.decoration(
                          AppStrings.get('training', lang),
                          context: context,
                          prefixIcon: Icon(Icons.school, color: subColor),
                        ),
                        hint: Shimmer.fromColors(
                          baseColor: subColor.withValues(alpha: 0.3),
                          highlightColor: subColor.withValues(alpha: 0.1),
                          child: Container(
                            height: 16,
                            width: 160,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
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
                        items: _batches
                            .map(
                              (b) => DropdownMenuItem(
                                value: b.id,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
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
                        onChanged: (v) => setState(() => _selectedBatchId = v),
                        validator: (v) => v == null
                            ? AppStrings.get('batch_required', lang)
                            : null,
                      ),
                      const SizedBox(height: 16),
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
                        items: _trainings
                            .map(
                              (t) => DropdownMenuItem(
                                value: t.id,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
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
                        onChanged: (v) =>
                            setState(() => _selectedTrainingId = v),
                        validator: (v) => v == null
                            ? AppStrings.get('training_required', lang)
                            : null,
                      ),
                    ],
                    const SizedBox(height: 40),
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
                    const SizedBox(height: 24),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LoginScreen(languageCode: lang),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: isDark
                            ? Colors.white
                            : const Color(0xFF6366F1),
                      ),
                      child: Text(
                        AppStrings.get('have_account', lang),
                        style: const TextStyle(fontWeight: FontWeight.w600),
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
