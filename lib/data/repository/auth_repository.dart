import 'package:gato/domain/models/user.dart';
import 'package:pocketbase/pocketbase.dart';

/// Accounts and the current session.
class AuthRepository {
  AuthRepository(this._pb);

  final PocketBase _pb;

  bool get isSignedIn => _pb.authStore.isValid;

  /// The signed-in user, or null for visitors.
  User? get currentUser {
    final record = _pb.authStore.record;
    if (!isSignedIn || record == null) return null;
    return User(
      id: record.id,
      email: record.getStringValue('email'),
      name: record.getStringValue('name'),
      joined: DateTime.parse(record.getStringValue('created')).toLocal(),
    );
  }

  Future<void> signIn(String email, String password) =>
      _pb.collection('users').authWithPassword(email, password);

  Future<void> signUp(String email, String password) async {
    await _pb
        .collection('users')
        .create(
          body: {
            'email': email,
            'password': password,
            'passwordConfirm': password,
          },
        );
    await signIn(email, password);
  }

  void signOut() => _pb.authStore.clear();
}
