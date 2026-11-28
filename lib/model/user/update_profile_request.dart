import 'user_profile.dart';

class UpdateProfileRequest {
  final String fullName;
  final String mobile;
  final int age;

  /// Data URI: "data:image/jpeg;base64,...". null = keep the current photo.
  final String? profileImage;

  /// null = leave the preferences out of the body (server keeps them).
  final UserPreferences? preferences;

  const UpdateProfileRequest({
    required this.fullName,
    required this.mobile,
    required this.age,
    this.profileImage,
    this.preferences,
  });

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'mobile': mobile,
    'age': age,
    if (profileImage != null) 'profile_image': profileImage,
    if (preferences != null) 'preferences': preferences!.toJson(),
  };
}