import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/validators.dart';
import '../services/auth_service.dart';

enum _ResetStep { email, otp, password }

class _ForgotColors {
  static const dialogBackground = Color(0xFFFCFAF7);
  static const dialogBorder = Color(0xFFECE3D3);
  static const headerTopGradientStart = Color(0xFF4E5A45);
  static const headerTopGradientMiddle = Color(0xFF68775C);
  static const headerTopGradientEnd = Color(0xFFC87961);
  static const headerBackgroundStart = Color(0xFFF7F3EB);
  static const headerBackgroundEnd = Color(0xFFF2EEE5);
  static const headerBorder = Color(0xFFE5DDCE);
  static const accent = Color(0xFF5D6953);
  static const accentButton = Color(0xFFC87961);
  static const accentButtonHoverTone = Color(0xFFB86A54);
  static const textPrimary = Color(0xFF1C1917);
  static const textMuted = Color(0xFF57534E);
  static const textSubtle = Color(0xFF78716C);
  static const inputBackground = Color(0xFFF6F8F3);
  static const inputBorder = Color(0xFFE5DDCE);
  static const errorBackground = Color(0xFFFAEEE5);
  static const errorBorder = Color(0xFFF3D7CB);
  static const errorText = Color(0xFFB24832);
  static const successBackground = Color(0xFFF6F8F3);
  static const successBorder = Color(0xFFD9E2D2);
  static const successText = Color(0xFF46513F);
}

class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  final _authService = AuthService();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  _ResetStep _step = _ResetStep.email;
  bool _isLoading = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  String _error = '';
  String _success = '';
  String _resetToken = '';
  int _otpExpiresIn = 300;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.initialEmail?.trim() ?? '';
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final normalizedEmail = _emailController.text.trim().toLowerCase();
    final emailError = Validators.email(normalizedEmail);
    if (emailError != null) {
      setState(() {
        _error = emailError;
        _success = '';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
      _success = '';
    });

    try {
      final message = await _authService.forgotPassword(email: normalizedEmail);
      if (!mounted) return;
      setState(() {
        _step = _ResetStep.otp;
        _success = message;
        _error = '';
        _otpController.clear();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _extractErrorMessage(error);
        _success = '';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(() {
        _error = 'Please enter the valid 6-digit OTP.';
        _success = '';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
      _success = '';
    });

    try {
      final result = await _authService.verifyResetOtp(
        email: _emailController.text.trim().toLowerCase(),
        otp: otp,
      );
      if (!mounted) return;
      setState(() {
        _resetToken = result.resetToken;
        _otpExpiresIn = result.expiresIn;
        _step = _ResetStep.password;
        _success = 'OTP verified successfully.';
        _error = '';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _extractErrorMessage(error);
        _success = '';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (newPassword.length < 8) {
      setState(() {
        _error = 'Password must contain at least 8 characters.';
        _success = '';
      });
      return;
    }

    if (newPassword.length > 128) {
      setState(() {
        _error = 'Password cannot exceed 128 characters.';
        _success = '';
      });
      return;
    }

    if (newPassword != confirmPassword) {
      setState(() {
        _error = 'The passwords do not match.';
        _success = '';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
      _success = '';
    });

    try {
      final message = await _authService.resetPassword(
        email: _emailController.text.trim().toLowerCase(),
        resetToken: _resetToken,
        newPassword: newPassword,
      );
      if (!mounted) return;
      setState(() {
        _success = message;
        _error = '';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _extractErrorMessage(error);
        _success = '';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _backToEmailStep() {
    setState(() {
      _step = _ResetStep.email;
      _error = '';
      _success = '';
      _otpController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_step) {
      _ResetStep.email => 'Forgot Password?',
      _ResetStep.otp => 'Verify Your OTP',
      _ResetStep.password => 'Create New Password',
    };

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Container(
          decoration: BoxDecoration(
            color: _ForgotColors.dialogBackground,
            border: Border.all(color: _ForgotColors.dialogBorder),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 8,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _ForgotColors.headerTopGradientStart,
                        _ForgotColors.headerTopGradientMiddle,
                        _ForgotColors.headerTopGradientEnd,
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: _ForgotColors.headerBorder),
                    ),
                    gradient: LinearGradient(
                      colors: [
                        _ForgotColors.headerBackgroundStart,
                        _ForgotColors.headerBackgroundEnd,
                      ],
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: _ForgotColors.accent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.lock_outline,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ACCOUNT RECOVERY',
                              style: TextStyle(
                                fontSize: 11,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w800,
                                color: _ForgotColors.accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: _ForgotColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _buildSubtitle(),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                        color: _ForgotColors.textSubtle,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StepIndicator(step: _step),
                      const SizedBox(height: 16),
                      if (_error.isNotEmpty) ...[
                        _FeedbackBanner(
                          message: _error,
                          backgroundColor: _ForgotColors.errorBackground,
                          borderColor: _ForgotColors.errorBorder,
                          textColor: _ForgotColors.errorText,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_success.isNotEmpty) ...[
                        _FeedbackBanner(
                          message: _success,
                          backgroundColor: _ForgotColors.successBackground,
                          borderColor: _ForgotColors.successBorder,
                          textColor: _ForgotColors.successText,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_step == _ResetStep.email) _buildEmailStep(),
                      if (_step == _ResetStep.otp) _buildOtpStep(),
                      if (_step == _ResetStep.password) _buildPasswordStep(),
                      if (_step == _ResetStep.password &&
                          _success.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _isLoading
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: _ForgotColors.inputBorder,
                              ),
                              foregroundColor: _ForgotColors.textMuted,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Back to sign in'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubtitle() {
    final text = switch (_step) {
      _ResetStep.email => 'Enter your registered work email. We will send you a password reset OTP.',
      _ResetStep.otp =>
        'Enter the 6-digit verification code sent to ${_emailController.text.trim().toLowerCase()}.',
      _ResetStep.password =>
        'Your email has been verified. Enter your new password below.',
    };

    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        color: _ForgotColors.textMuted,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildEmailStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Registered Work Email',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: _ForgotColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (!_isLoading) {
              _sendOtp();
            }
          },
          enabled: !_isLoading,
          decoration: _decoration('you@company.com'),
        ),
        const SizedBox(height: 14),
        _ActionButton(
          isLoading: _isLoading,
          label: 'Send Verification OTP',
          loadingLabel: 'Sending OTP...',
          onPressed: _sendOtp,
        ),
      ],
    );
  }

  Widget _buildOtpStep() {
    final validForMinutes = (_otpExpiresIn / 60).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '6-Digit OTP',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: _ForgotColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          maxLength: 6,
          enabled: !_isLoading,
          onChanged: (value) {
            final filtered = value.replaceAll(RegExp(r'\D'), '');
            if (filtered != value) {
              _otpController.value = TextEditingValue(
                text: filtered,
                selection: TextSelection.collapsed(offset: filtered.length),
              );
            }
            setState(() {});
          },
          onSubmitted: (_) {
            if (!_isLoading) {
              _verifyOtp();
            }
          },
          decoration: _decoration('Enter 6-digit OTP')
              .copyWith(counterText: ''),
        ),
        const SizedBox(height: 6),
        Text(
          'The OTP is valid for $validForMinutes minutes.',
          style: const TextStyle(fontSize: 12, color: _ForgotColors.textSubtle),
        ),
        const SizedBox(height: 14),
        _ActionButton(
          isLoading: _isLoading,
          label: 'Verify OTP',
          loadingLabel: 'Verifying...',
          enabled: _otpController.text.trim().length == 6,
          onPressed: _verifyOtp,
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: _isLoading ? null : _backToEmailStep,
          style: TextButton.styleFrom(foregroundColor: _ForgotColors.accent),
          child: const Text(
            'Change email address',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'New Password',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: _ForgotColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _newPasswordController,
          obscureText: !_showNewPassword,
          textInputAction: TextInputAction.next,
          enabled: !_isLoading,
          decoration: _decoration('Enter new password').copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                _showNewPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: _isLoading
                  ? null
                  : () => setState(() {
                      _showNewPassword = !_showNewPassword;
                    }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Confirm New Password',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: _ForgotColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _confirmPasswordController,
          obscureText: !_showConfirmPassword,
          textInputAction: TextInputAction.done,
          enabled: !_isLoading,
          onSubmitted: (_) {
            if (!_isLoading) {
              _resetPassword();
            }
          },
          decoration: _decoration('Confirm new password').copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                _showConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: _isLoading
                  ? null
                  : () => setState(() {
                      _showConfirmPassword = !_showConfirmPassword;
                    }),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Password must be between 8 and 128 characters.',
          style: TextStyle(fontSize: 12, color: _ForgotColors.textSubtle),
        ),
        const SizedBox(height: 14),
        _ActionButton(
          isLoading: _isLoading,
          label: 'Reset Password',
          loadingLabel: 'Resetting Password...',
          onPressed: _resetPassword,
        ),
      ],
    );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      filled: true,
      fillColor: _ForgotColors.inputBackground,
      hintText: hint,
      hintStyle: const TextStyle(color: _ForgotColors.textSubtle),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _ForgotColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _ForgotColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _ForgotColors.accent, width: 1.4),
      ),
    );
  }

  String _extractErrorMessage(Object error) {
    if (error is ApiException) {
      return error.message;
    }

    return error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});

  final _ResetStep step;

  @override
  Widget build(BuildContext context) {
    final activeIndex = _ResetStep.values.indexOf(step);
    return Row(
      children: List.generate(_ResetStep.values.length, (index) {
        final completed = index < activeIndex;
        final active = index == activeIndex;
        final accent = completed || active;
        return Expanded(
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent
                      ? _ForgotColors.accent
                      : const Color(0xFFE5E7EB),
                ),
                child: Text(
                  completed ? '✓' : '${index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    color: accent ? Colors.white : const Color(0xFF9CA3AF),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (index != _ResetStep.values.length - 1)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: completed
                          ? _ForgotColors.accent
                          : const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.isLoading,
    required this.label,
    required this.loadingLabel,
    required this.onPressed,
    this.enabled = true,
  });

  final bool isLoading;
  final String label;
  final String loadingLabel;
  final bool enabled;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    final actionable = enabled && !isLoading;
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: actionable ? () => onPressed() : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: _ForgotColors.accentButton,
          disabledBackgroundColor: _ForgotColors.accentButtonHoverTone
              .withValues(alpha: 0.6),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(loadingLabel),
                ],
              )
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
  });

  final String message;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }
}
