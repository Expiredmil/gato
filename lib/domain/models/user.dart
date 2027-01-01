/// A signed-in person.
class User {
  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.joined,
  });

  final String id;
  final String email;
  final String name;
  final DateTime joined;
}
