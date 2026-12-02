import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';

import '../../../core/utils/validators.dart';
import '../../../redux/app_state.dart';
import '../redux/auth_actions.dart';
import '../redux/auth_state.dart';

class AppColors {
  static const primaryBackground = Color(0xFFFBF7F0);
  static const cardBackground = Colors.white;
  static const cardBorder = Color(0xFFEBE4D6);
  static const darkText = Color(0xFF1C1917);
  static const heroMutedText = Color(0xFF495341);
  static const bodyMutedText = Color(0xFF78716C);
  static const inputFieldBg = Color(0xFFF6F8F3);
  static const inputBorderColor = Color(0xFFEBE4D6);
  static const inputLabelColor = Color(0xFF1C1917);
  static const placeholderText = Color(0xFFA8A29E);
  static const iconMuted = Color(0xFF707C65);
  static const ctaButtonBg = Color(0xFF333B2E);
  static const sagePrimary = Color(0xFF5D6953);
  static const sageMuted = Color(0xFF848F76);
  static const sand = Color(0xFFE3BF96);
  static const terracotta = Color(0xFFC85D44);
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _agreedToTerms = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    if (StoreProvider.of<AppState>(context).state.auth.status ==
        AuthStatus.loading) {
      return;
    }

    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    final usernameError = Validators.email(username);
    final passwordError = Validators.password(password);
    if (usernameError != null || passwordError != null) {
      _showSnack(context, usernameError ?? passwordError!);
      return;
    }

    if (!_agreedToTerms) {
      _showSnack(context, 'Please agree to the Terms & Conditions');
      return;
    }

    StoreProvider.of<AppState>(context)
        .dispatch(LoginSubmitAction(email: username, password: password));
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.ctaButtonBg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _LoginBackgroundPainter()),
          ),
          SafeArea(
            child: StoreConnector<AppState, AuthState>(
              converter: (store) => store.state.auth,
              onWillChange: (previous, current) {
                if (current.status == AuthStatus.failure &&
                    current.errorMessage != null &&
                    current.errorMessage != previous?.errorMessage) {
                  _showSnack(context, current.errorMessage!);
                }
              },
              builder: (context, authState) {
                final isLoading = authState.status == AuthStatus.loading;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Your\nattendance.\nAll in one place.',
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w800,
                                      height: 1.12,
                                      letterSpacing: -0.6,
                                      color: AppColors.darkText,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Sign in to view your attendance and records.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      height: 1.4,
                                      color: AppColors.heroMutedText,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Stack(
                                    clipBehavior: Clip.none,
                                    alignment: Alignment.topCenter,
                                    children: [
                                      Container(
                                        width: double.infinity,
                                        margin: const EdgeInsets.only(top: 64),
                                        padding: const EdgeInsets.fromLTRB(
                                          24,
                                          80,
                                          24,
                                          20,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.cardBackground,
                                          borderRadius:
                                              BorderRadius.circular(32),
                                          border: Border.all(
                                            color: AppColors.cardBorder,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF483C2D)
                                                  .withValues(alpha: 0.08),
                                              blurRadius: 32,
                                              offset: const Offset(0, 12),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Center(
                                              child: Text(
                                                'Sign in',
                                                style: TextStyle(
                                                  fontSize: 24,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.darkText,
                                                  letterSpacing: -0.3,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            const Center(
                                              child: Text(
                                                'Use your organization account.',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                  color:
                                                      AppColors.bodyMutedText,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            _fieldLabel('Email address'),
                                            const SizedBox(height: 6),
                                            _inputField(
                                              controller: _usernameController,
                                              hint: 'name@organization.com',
                                              icon: Icons.email_outlined,
                                              enabled: !isLoading,
                                              keyboardType:
                                                  TextInputType.emailAddress,
                                              textInputAction:
                                                  TextInputAction.next,
                                            ),
                                            const SizedBox(height: 12),
                                            _fieldLabel('Password'),
                                            const SizedBox(height: 6),
                                            _inputField(
                                              controller: _passwordController,
                                              hint: 'Enter your password',
                                              icon: Icons.lock_outline,
                                              obscure: !_isPasswordVisible,
                                              enabled: !isLoading,
                                              textInputAction:
                                                  TextInputAction.done,
                                              onSubmitted: () =>
                                                  _submit(context),
                                              suffix: IconButton(
                                                tooltip: _isPasswordVisible
                                                    ? 'Hide password'
                                                    : 'Show password',
                                                onPressed: isLoading
                                                    ? null
                                                    : () => setState(() {
                                                        _isPasswordVisible =
                                                            !_isPasswordVisible;
                                                      }),
                                                icon: Icon(
                                                  _isPasswordVisible
                                                      ? Icons
                                                          .visibility_outlined
                                                      : Icons
                                                          .visibility_off_outlined,
                                                  color:
                                                      AppColors.bodyMutedText,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                Checkbox(
                                                  value: _agreedToTerms,
                                                  activeColor:
                                                      AppColors.ctaButtonBg,
                                                  checkColor: Colors.white,
                                                  side: const BorderSide(
                                                    color: AppColors.iconMuted,
                                                  ),
                                                  onChanged: isLoading
                                                      ? null
                                                      : (value) => setState(() {
                                                          _agreedToTerms =
                                                              value ?? false;
                                                        }),
                                                ),
                                                const Expanded(
                                                  child: Text(
                                                    'I agree with Terms & Conditions',
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      color: AppColors
                                                          .bodyMutedText,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            SizedBox(
                                              width: double.infinity,
                                              height: 50,
                                              child: ElevatedButton(
                                                onPressed: isLoading
                                                    ? null
                                                    : () => _submit(context),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.ctaButtonBg,
                                                  disabledBackgroundColor:
                                                      AppColors.ctaButtonBg
                                                          .withValues(
                                                        alpha: 0.6,
                                                      ),
                                                  elevation: 4,
                                                  shadowColor: AppColors
                                                      .ctaButtonBg
                                                      .withValues(alpha: 0.30),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      16,
                                                    ),
                                                  ),
                                                ),
                                                child: isLoading
                                                    ? const SizedBox(
                                                        width: 22,
                                                        height: 22,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2.2,
                                                          color: Colors.white,
                                                        ),
                                                      )
                                                    : const FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Text(
                                                              'Sign in to portal',
                                                              style: TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 15,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                              ),
                                                            ),
                                                            SizedBox(width: 8),
                                                            Icon(
                                                              Icons
                                                                  .arrow_forward,
                                                              size: 18,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                GestureDetector(
                                                  onTap: isLoading
                                                      ? null
                                                      : () {
                                                          // TODO: Navigate to Change Password
                                                        },
                                                  child: const Text(
                                                    'Change password',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors
                                                          .bodyMutedText,
                                                    ),
                                                  ),
                                                ),
                                                GestureDetector(
                                                  onTap: isLoading
                                                      ? null
                                                      : () {
                                                          // TODO: Navigate to Forgot Password
                                                        },
                                                  child: const Text(
                                                    'Forgot password?',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors.darkText,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Positioned(
                                        top: 0,
                                        child: Container(
                                          width: 128,
                                          height: 128,
                                          decoration: BoxDecoration(
                                            color: AppColors.ctaButtonBg,
                                            borderRadius:
                                                BorderRadius.circular(28),
                                            border: Border.all(
                                              color: AppColors.cardBackground,
                                              width: 3,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFF483C2D)
                                                    .withValues(alpha: 0.16),
                                                blurRadius: 18,
                                                offset: const Offset(0, 6),
                                              ),
                                            ],
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(25),
                                            child: Image.asset(
                                              'assets/images/logo.png',
                                              fit: BoxFit.cover,
                                              semanticLabel: 'Nandgate logo',
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const Center(
                                    child: Text(
                                      'By continuing, you agree to our\n'
                                      'Terms of Service  ·  Privacy Policy',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.heroMutedText,
                                        fontWeight: FontWeight.w500,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.inputLabelColor,
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    bool enabled = true,
    Widget? suffix,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    VoidCallback? onSubmitted,
  }) {
    OutlineInputBorder border(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: controller,
      obscureText: obscure,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onSubmitted: (_) => onSubmitted?.call(),
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.darkText,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.inputFieldBg,
        hintText: hint,
        hintStyle: const TextStyle(
          color: AppColors.placeholderText,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(icon, color: AppColors.iconMuted, size: 20),
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: border(AppColors.inputBorderColor),
        enabledBorder: border(AppColors.inputBorderColor),
        focusedBorder: border(AppColors.sagePrimary, width: 1.5),
        disabledBorder: border(AppColors.inputBorderColor),
      ),
    );
  }
}

class _LoginBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint fill(Color color) => Paint()..color = color.withValues(alpha: 0.9);

    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(w * 0.25, h * 0.025, w * 0.17, h * 0.145, 0, h * 0.16)
        ..close(),
      fill(AppColors.sageMuted),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.64, 0)
        ..quadraticBezierTo(w * 0.73, h * 0.09, w, h * 0.085)
        ..lineTo(w, 0)
        ..close(),
      fill(AppColors.sand),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.69, h)
        ..quadraticBezierTo(w * 0.82, h * 0.935, w, h * 0.92)
        ..lineTo(w, h)
        ..close(),
      fill(AppColors.terracotta),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}