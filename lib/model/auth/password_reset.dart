/// Body of POST /api/v1/auth/forgot-password.
class ForgotPasswordRequest {
  final String identifier;

  const ForgotPasswordRequest({required this.identifier});

  Map<String, dynamic> toJson() => {'identifier': identifier};
}

/// Response: { "message": "...", "mock_otp": "978841" }
///
/// `mock_otp` only exists on the mock backend; a real backend sends the OTP
/// by email / SMS and omits it, so it is optional here.
class ForgotPasswordResponse {
  final String message;
  final String? mockOtp;

  const ForgotPasswordResponse({required this.message, this.mockOtp});

  factory ForgotPasswordResponse.fromJson(Map<String, dynamic> json) =>
      ForgotPasswordResponse(
        message: json['message'] as String? ?? '',
        mockOtp: json['mock_otp']?.toString(),
      );
}

/// Body of POST /api/v1/auth/verify-otp.
class VerifyOtpRequest {
  final String identifier;
  final String otp;

  const VerifyOtpRequest({required this.identifier, required this.otp});

  Map<String, dynamic> toJson() => {'identifier': identifier, 'otp': otp};
}

/// Response: { "message": "...", "reset_token": "...", "expires_in": 600 }
class VerifyOtpResponse {
  final String message;
  final String resetToken;

  /// Lifetime of [resetToken] in seconds.
  final int expiresIn;

  const VerifyOtpResponse({
    required this.message,
    required this.resetToken,
    required this.expiresIn,
  });

  factory VerifyOtpResponse.fromJson(Map<String, dynamic> json) {
    final token = json['reset_token'] as String?;
    if (token == null || token.isEmpty) {
      throw const FormatException('reset_token missing');
    }
    return VerifyOtpResponse(
      message: json['message'] as String? ?? '',
      resetToken: token,
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Body of POST /api/v1/auth/reset-password.
class ResetPasswordRequest {
  final String resetToken;
  final String newPassword;

  const ResetPasswordRequest({
    required this.resetToken,
    required this.newPassword,
  });

  Map<String, dynamic> toJson() => {
    'reset_token': resetToken,
    'new_password': newPassword,
  };
}