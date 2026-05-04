import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/auth_service.dart';

class ForgotPasswordSheet extends ConsumerStatefulWidget {
  final String? initialEmail;

  const ForgotPasswordSheet({super.key, this.initialEmail});

  @override
  ConsumerState<ForgotPasswordSheet> createState() =>
      _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends ConsumerState<ForgotPasswordSheet> {
  int _currentStep = 0; // 0: Mobile, 1: OTP, 2: Send reset link

  final _mobileController = TextEditingController();
  final _otpController = TextEditingController();
  late final TextEditingController _emailController;

  bool _isLoading = false;
  String? _mobileError;
  String? _otpError;
  String? _emailError;
  String? _verificationId;
  int? _resendToken;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _mobileController.dispose();
    _otpController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp({bool isResend = false}) async {
    final mobile = _mobileController.text.trim();
    if (mobile.isEmpty) {
      setState(
        () =>
            _mobileError =
                'Please enter your mobile number in international format.',
      );
      return;
    }

    setState(() {
      _mobileError = null;
      _otpError = null;
      _isLoading = true;
    });

    try {
      final challenge = await ref
          .read(authServiceProvider)
          .sendOtp(mobile, forceResendingToken: isResend ? _resendToken : null);

      if (!mounted) return;

      _otpController.clear();
      setState(() {
        _isLoading = false;
        _verificationId = challenge.verificationId;
        _resendToken = challenge.resendToken ?? _resendToken;
        _currentStep = challenge.autoVerified ? 2 : 1;
      });

      if (challenge.autoVerified) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('OTP was auto-verified on this device.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (isResend) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A new OTP has been sent.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _mobileError = ref.read(authServiceProvider).otpErrorMessage(error);
      });
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if ((_verificationId ?? '').isEmpty) {
      setState(() => _otpError = 'Session expired. Please resend OTP.');
      return;
    }
    if (otp.length < 6) {
      setState(() => _otpError = 'Please enter the 6-digit OTP');
      return;
    }

    setState(() {
      _otpError = null;
      _isLoading = true;
    });

    try {
      await ref
          .read(authServiceProvider)
          .verifyOtp(verificationId: _verificationId!, otp: otp);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _currentStep = 2;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _otpError = ref.read(authServiceProvider).otpErrorMessage(error);
      });
    }
  }

  Future<void> _sendResetLink() async {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      setState(() => _emailError = 'Please enter a valid email address');
      return;
    }

    setState(() {
      _emailError = null;
      _isLoading = true;
    });

    try {
      await ref.read(authServiceProvider).sendPasswordResetEmail(email);
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Reset link sent. Check your email to set a new password.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _emailError = ref
            .read(authServiceProvider)
            .passwordResetErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Forgot Password',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _currentStep == 0
                ? 'Enter your mobile number to receive a one-time password.'
                : _currentStep == 1
                ? 'Enter the 6-digit code sent to ${_mobileController.text}'
                : 'Enter your account email to receive a secure reset link.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 24),

          // STEP 0: MOBILE
          if (_currentStep == 0) ...[
            TextField(
              controller: _mobileController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Mobile Number (e.g. +14155552671)',
                prefixIcon: const Icon(Icons.phone_outlined),
                errorText: _mobileError,
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildSubmitBtn('Send OTP', () => _sendOtp()),
          ],

          // STEP 1: OTP
          if (_currentStep == 1) ...[
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '6-Digit OTP',
                prefixIcon: const Icon(Icons.security_outlined),
                errorText: _otpError,
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  borderSide: BorderSide.none,
                ),
              ),
              maxLength: 6,
            ),
            const SizedBox(height: 16),
            _buildSubmitBtn('Verify', _verifyOtp),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isLoading ? null : () => _sendOtp(isResend: true),
              child: const Text('Resend OTP'),
            ),
          ],

          // STEP 2: SEND RESET EMAIL
          if (_currentStep == 2) ...[
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Account Email',
                prefixIcon: const Icon(Icons.email_outlined),
                errorText: _emailError,
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildSubmitBtn('Send Reset Link', _sendResetLink),
          ],
        ],
      ),
    );
  }

  Widget _buildSubmitBtn(String text, VoidCallback onPressed) {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          ),
        ),
        child:
            _isLoading
                ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                : Text(
                  text,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
      ),
    );
  }
}
