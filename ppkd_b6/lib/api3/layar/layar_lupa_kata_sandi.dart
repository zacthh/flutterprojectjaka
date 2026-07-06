import 'package:flutter/material.dart';

import '../layanan/layanan_api.dart';
import '../layanan/teks_aplikasi.dart';
import '../tema/tema_aplikasi.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String languageCode;
  const ForgotPasswordScreen({super.key, this.languageCode = 'id'});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();

  final _formKeyEmail = GlobalKey<FormState>();
  final _formKeyOtp = GlobalKey<FormState>();

  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  bool _otpSent = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<void> _sendOtp() async {
    if (_formKeyEmail.currentState != null &&
        !_formKeyEmail.currentState!.validate()) {
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _apiService.forgotPassword(_emailController.text.trim());
      _showSnackBar(
        AppStrings.get('otp_sent_success', widget.languageCode),
        Colors.green,
      );
      setState(() => _otpSent = true);
    } catch (e) {
      _showSnackBar(
        e.toString().replaceAll('Exception: ', ''),
        Colors.redAccent,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_formKeyOtp.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _apiService.resetPassword(
        email: _emailController.text.trim(),
        otp: _otpController.text.trim(),
        newPassword: _passwordController.text,
      );
      _showSnackBar(
        AppStrings.get('password_changed_success', widget.languageCode),
        Colors.green,
      );
      if (!mounted) return;
      Navigator.pop(context); // Return to login screen
    } catch (e) {
      _showSnackBar(
        e.toString().replaceAll('Exception: ', ''),
        Colors.redAccent,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(),
        iconTheme: IconThemeData(color: txtColor),
      ),
      extendBodyBehindAppBar: true,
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
              child: _otpSent
                  ? _buildOtpForm(txtColor, subColor, lang, isDark)
                  : _buildEmailForm(txtColor, subColor, lang, isDark),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(bool isDark) {
    final containerColor = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.black.withValues(alpha: 0.05);
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.3)
        : Colors.black.withValues(alpha: 0.1);

    return Center(
      child: Container(
        width: 80,
        height: 80,
        padding: EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: containerColor,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(color: shadowColor, blurRadius: 20, offset: Offset(0, 8)),
          ],
        ),
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              'assets/images/logo-absensi.jpg',
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    String title,
    String desc,
    Color txtColor,
    Color subColor,
  ) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: txtColor,
            letterSpacing: 0.5,
          ),
        ),
        SizedBox(height: 8),
        Text(
          desc,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: subColor),
        ),
      ],
    );
  }

  Widget _buildEmailForm(
    Color txtColor,
    Color subColor,
    String lang,
    bool isDark,
  ) {
    return Form(
      key: _formKeyEmail,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildLogo(isDark),
          SizedBox(height: 16),
          _buildHeader(
            AppStrings.get('forgot_password', lang),
            AppStrings.get('send_otp_desc', lang),
            txtColor,
            subColor,
          ),
          SizedBox(height: 24),
          TextFormField(
            controller: _emailController,
            style: TextStyle(color: txtColor),
            decoration: GlassInput.decoration(
              AppStrings.get('email', lang),
              context: context,
              prefixIcon: Icon(Icons.email, color: subColor),
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (value) => (value == null || value.isEmpty)
                ? AppStrings.get('email_required_forgot', lang)
                : null,
          ),
          SizedBox(height: 32),
          _isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(txtColor),
                  ),
                )
              : GlassPrimaryButton(
                  label: AppStrings.get('send_otp', lang),
                  onPressed: _sendOtp,
                ),
        ],
      ),
    );
  }

  Widget _buildOtpForm(
    Color txtColor,
    Color subColor,
    String lang,
    bool isDark,
  ) {
    return Form(
      key: _formKeyOtp,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildLogo(isDark),
          SizedBox(height: 16),
          _buildHeader(
            AppStrings.get('reset_password', lang),
            AppStrings.get('enter_otp_desc', lang),
            txtColor,
            subColor,
          ),
          SizedBox(height: 24),
          TextFormField(
            controller: _otpController,
            style: TextStyle(color: txtColor),
            decoration: GlassInput.decoration(
              AppStrings.get('otp_code', lang),
              context: context,
              prefixIcon: Icon(Icons.pin, color: subColor),
            ),
            keyboardType: TextInputType.number,
            validator: (value) => (value == null || value.isEmpty)
                ? AppStrings.get('otp_required', lang)
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            style: TextStyle(color: txtColor),
            decoration: GlassInput.decoration(
              AppStrings.get('new_password', lang),
              context: context,
              prefixIcon: Icon(Icons.lock, color: subColor),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: subColor,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
            ),
            obscureText: _obscurePassword,
            validator: (value) => (value == null || value.length < 6)
                ? AppStrings.get('new_password_min', lang)
                : null,
          ),
          SizedBox(height: 32),
          _isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(txtColor),
                  ),
                )
              : GlassPrimaryButton(
                  label: AppStrings.get('save', lang),
                  onPressed: _resetPassword,
                ),
          SizedBox(height: 16),
          TextButton(
            onPressed: _isLoading
                ? null
                : () {
                    if (_emailController.text.trim().isNotEmpty) {
                      _sendOtp();
                    }
                  },
            child: Text(
              AppStrings.get('resend_otp', lang),
              style: TextStyle(color: txtColor, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: _isLoading
                ? null
                : () {
                    setState(() => _otpSent = false);
                  },
            child: Text(
              AppStrings.get('change_email', lang),
              style: TextStyle(color: subColor),
            ),
          ),
        ],
      ),
    );
  }
}
