import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../model/home/home_data.dart';
import '../../../repository/home/home_repository.dart';
import '../../../repository/user/user_repository.dart';

/// Data of the Home tab and the drawer header.
///
/// autoDispose: the Home tab keeps it alive while the user is logged in, and
/// it is dropped on logout, so the next account never sees old data.
final homeProvider = FutureProvider.autoDispose<HomeData>(
      (ref) => ref.watch(homeRepositoryProvider).fetchHome(),
  retry: (retryCount, error) => null, // show errors immediately
);

/// Email of the signed-in user. The home API does not send it, so it comes
/// from GET /users/me. Keyed by user id: another account gets its own entry.
final userEmailProvider = FutureProvider.autoDispose.family<String, String>(
      (ref, userId) async {
    final user = await ref.watch(userRepositoryProvider).fetchMe();
    ref.keepAlive(); // loaded once, not on every drawer open
    return user.email;
  },
  retry: (retryCount, error) => null,
);