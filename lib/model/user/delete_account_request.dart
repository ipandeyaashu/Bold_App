/// Body of DELETE /api/v1/users/me.
class DeleteAccountRequest {
  final String currentPassword;

  const DeleteAccountRequest({required this.currentPassword});

  Map<String, dynamic> toJson() => {'current_password': currentPassword};
}