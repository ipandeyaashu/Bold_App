/// Response of the login API:
/// { access_token, refresh_token, token_type, expires_in }
class AuthResponse {
  final String accessToken;
  final String refreshToken;
  final String tokenType;

  /// Access-token lifetime in seconds (e.g. 900).
  final int expiresIn;

  const AuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresIn,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final access = json['access_token'] as String?;
    if (access == null || access.isEmpty) {
      throw const FormatException('access_token missing');
    }
    return AuthResponse(
      accessToken: access,
      refreshToken: json['refresh_token'] as String? ?? '',
      tokenType: json['token_type'] as String? ?? 'bearer',
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'token_type': tokenType,
    'expires_in': expiresIn,
  };

  /// Value for the Authorization header: "Bearer ".
  String get authorizationHeader => 'Bearer $accessToken';
}