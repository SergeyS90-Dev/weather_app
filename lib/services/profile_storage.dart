import '../models/user_profile.dart';

abstract class ProfileStorage {
  Future<UserProfile?> load();
  Future<void> save(UserProfile profile);
}
