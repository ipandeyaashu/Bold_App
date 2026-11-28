/// Body of POST /api/v1/auth/login.
class LoginRequest {
  final String email;
  final String password;

  const LoginRequest({required this.email, required this.password});

  Map<String, dynamic> toJson() => {
    'identifier': email,
    'password': password,
  };
}