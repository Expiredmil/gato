/// One photo in the public collection.
class Photo {
  const Photo({
    required this.id,
    required this.ownerId,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.message,
    required this.tags,
    required this.date,
  });

  final String id;
  final String ownerId;
  final String imageUrl;
  final String thumbnailUrl;
  final String message;
  final List<String> tags;
  final DateTime date;
}

/// Turns "Orange, #sleepy" into `[orange, sleepy]`.
List<String> parseTags(String input) => input
    .toLowerCase()
    .split(RegExp(r'[\s,#]+'))
    .where((tag) => tag.isNotEmpty)
    .toSet()
    .take(10)
    .toList();
