import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/shared_prefs_provider.dart';

/// MOCK KYC. Only a "done" flag is stored on this device, per user.
/// Aadhaar and PAN numbers are never saved or sent anywhere.
class KycNotifier extends Notifier<bool> {
  KycNotifier(this.userId);
  final String userId;

  static const mockOtp = '123456';
  String get _key => 'kyc_done_$userId';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_key) ?? false;

  Future<bool> verifyOtp(String otp) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!ref.mounted || otp != mockOtp) return false;
    await ref.read(sharedPreferencesProvider).setBool(_key, true);
    if (ref.mounted) state = true;
    return true;
  }
}

final kycProvider =
NotifierProvider.family<KycNotifier, bool, String>(KycNotifier.new);