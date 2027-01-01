import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

const pocketBaseUrl = String.fromEnvironment(
  'POCKETBASE_URL',
  defaultValue: 'http://127.0.0.1:8090',
);

/// Connects to the server, remembering the signed-in user between launches.
///
/// All repositories must share one client, because it holds the session.
Future<PocketBase> openPocketBase() async {
  const key = 'pb_auth';
  final prefs = await SharedPreferences.getInstance();
  final store = AsyncAuthStore(
    initial: prefs.getString(key),
    save: (data) => prefs.setString(key, data),
    clear: () => prefs.remove(key),
  );
  return PocketBase(pocketBaseUrl, authStore: store);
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
