import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/cat.dart';

const pocketBaseUrl = String.fromEnvironment(
  'POCKETBASE_URL',
  defaultValue: 'http://127.0.0.1:8090',
);

/// All communication with the server goes through here.
class CatRepository {
  CatRepository(this._pb);

  /// Creates a repository that remembers the signed-in user between launches.
  static Future<CatRepository> open() async {
    const key = 'pb_auth';
    final prefs = await SharedPreferences.getInstance();
    final store = AsyncAuthStore(
      initial: prefs.getString(key),
      save: (data) => prefs.setString(key, data),
      clear: () => prefs.remove(key),
    );
    return CatRepository(PocketBase(pocketBaseUrl, authStore: store));
  }

  static const pageSize = 30;

  final PocketBase _pb;

  bool get isSignedIn => _pb.authStore.isValid;

  bool isOwner(Cat cat) =>
      isSignedIn && _pb.authStore.record?.id == cat.ownerId;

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

  /// Returns one page of cats, newest first. Pages start at 1.
  Future<List<Cat>> fetchCats(int page) async {
    final result = await _pb
        .collection('cats')
        .getList(
          page: page,
          perPage: pageSize,
          skipTotal: true,
          sort: '-created,-id',
        );
    return [for (final record in result.items) Cat.fromRecord(_pb, record)];
  }

  Future<void> addCat({
    required Uint8List jpeg,
    required String message,
    required List<String> tags,
  }) => _pb
      .collection('cats')
      .create(
        body: {
          'owner': _pb.authStore.record!.id,
          'message': message,
          'tags': tags,
        },
        files: [
          http.MultipartFile.fromBytes('photo', jpeg, filename: 'cat.jpg'),
        ],
      );

  Future<void> deleteCat(Cat cat) => _pb.collection('cats').delete(cat.id);
}

/// A message for the user explaining why a request failed.
String describeError(Object error) {
  if (error is FormatException) return "That image format isn't supported.";
  if (error is! ClientException) return 'Something went wrong.';
  if (error.statusCode == 0) return "Can't reach the server.";
  if (error.statusCode == 429) return 'Too many attempts. Try again shortly.';

  // Validation errors look like {data: {email: {message: "..."}}}.
  final fields = error.response['data'];
  if (fields is Map && fields.isNotEmpty) {
    final first = fields.entries.first;
    final detail = first.value;
    if (detail is Map) return '${first.key}: ${detail['message']}';
  }
  return error.response['message']?.toString() ?? 'Something went wrong.';
}
