import 'package:flutter/material.dart';

import '../services/api_services.dart';
import '../services/app_strings.dart';
import '../theme/app_theme.dart';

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

  Future<void> _sendOtp() async {
    if (!_formKeyEmail.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _apiService.forgotPassword(_emailController.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OTP berhasil dikirim ke email Anda.'),
          backgroundColor: Colors.green,
        ),
      );
      setState(() => _otpSent = true);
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

  Future<void> _resetPassword() async {
    if (!_formKeyOtp.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _apiService.resetPassword(
        email: _emailController.text.trim(),
        otp: _otpController.text.trim(),
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.get('password_changed_success', widget.languageCode)),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context); // Return to login screen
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final txtColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final lang = widget.languageCode;

    final bgColors = isDark
        ? const [Color(0xFF1E3A8A), Color(0xFF020617)]
        : const [Color(0xFFEFF6FF), Color(0xFFBFDBFE)];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(),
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
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: GlassCard(
              child: _otpSent ? _buildOtpForm(txtColor, subColor, lang) : _buildEmailForm(txtColor, subColor, lang),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailForm(Color txtColor, Color subColor, String lang) {
    return Form(
      key: _formKeyEmail,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: GlassIconBadge(icon: Icons.lock_reset)),
          const SizedBox(height: 16),
          Text(
            AppStrings.get('forgot_password', lang),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: txtColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.get('send_otp_desc', lang),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: subColor),
          ),
          const SizedBox(height: 24),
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
          const SizedBox(height: 32),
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

  Widget _buildOtpForm(Color txtColor, Color subColor, String lang) {
    return Form(
      key: _formKeyOtp,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: GlassIconBadge(icon: Icons.vpn_key)),
          const SizedBox(height: 16),
          Text(
            'Reset Password',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: txtColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.get('enter_otp_desc', lang),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: subColor),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _otpController,
            style: TextStyle(color: txtColor),
            decoration: GlassInput.decoration(
              'Kode OTP',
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
          const SizedBox(height: 32),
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
        ],
      ),
    );
  }
}
