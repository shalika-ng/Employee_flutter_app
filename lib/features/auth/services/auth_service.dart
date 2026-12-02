import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/user_model.dart';

/// Talks to the employee auth endpoints. Kept framework-agnostic so it can
/// be unit tested without Redux or Flutter widgets involved.
class AuthService {
  AuthService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.loginEndpoint,
      body: {'email': email, 'password': password},
    );

    return LoginResult.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<RefreshResult> refresh({required String refreshToken}) async {
    final response = await _apiClient.post(
      ApiConstants.refreshEndpoint,
      body: {'refresh_token': refreshToken},
    );

    return RefreshResult.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<void> registerFcmToken({
    required String token,
    String? accessToken,
  }) async {
    await _apiClient.post(
      ApiConstants.fcmTokenEndpoint,
      body: {'token': token},
      token: accessToken,
    );
  }

  Future<String> forgotPassword({required String email}) async {
    final response = await _apiClient.post(
      ApiConstants.forgotPasswordEndpoint,
      body: {'email': email},
    );

    return response['message']?.toString() ??
        'If an account exists with this email, a password reset OTP has been sent.';
  }

  Future<VerifyResetOtpResult> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.verifyResetOtpEndpoint,
      body: {'email': email, 'otp': otp},
    );

    return VerifyResetOtpResult.fromJson(
      response['data'] as Map<String, dynamic>? ?? const {},
    );
  }

  Future<String> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.resetPasswordEndpoint,
      body: {
        'email': email,
        'reset_token': resetToken,
        'new_password': newPassword,
      },
    );

    return response['message']?.toString() ??
        'Password reset successfully. Please sign in with your new password.';
  }
}

class VerifyResetOtpResult {
  const VerifyResetOtpResult({
    required this.resetToken,
    required this.expiresIn,
  });

  factory VerifyResetOtpResult.fromJson(Map<String, dynamic> json) {
    final token = json['reset_token']?.toString() ?? '';
    if (token.isEmpty) {
      throw ApiException('The server did not return a reset token.');
    }

    return VerifyResetOtpResult(
      resetToken: token,
      expiresIn: json['expires_in'] is int
          ? json['expires_in'] as int
          : int.tryParse(json['expires_in']?.toString() ?? '') ?? 0,
    );
  }

  final String resetToken;
  final int expiresIn;
}
