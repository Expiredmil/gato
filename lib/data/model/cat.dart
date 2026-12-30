import 'package:pocketbase/pocketbase.dart';

/// One photo in the public cat repository.
class Cat {
  const Cat({
    required this.id,
    required this.ownerId,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.message,
    required this.tags,
  });

  factory Cat.fromRecord(PocketBase pb, RecordModel record) {
    final photo = record.getStringValue('photo');
    final tags = record.data['tags'];
    return Cat(
      id: record.id,
      ownerId: record.getStringValue('owner'),
      imageUrl: pb.files.getURL(record, photo).toString(),
      thumbnailUrl: pb.files.getURL(record, photo, thumb: '400x400').toString(),
      message: record.getStringValue('message'),
      // The server accepts any JSON here, so ignore anything unexpected.
      tags: tags is List ? tags.whereType<String>().toList() : const [],
    );
  }

  final String id;
  final String ownerId;
  final String imageUrl;
  final String thumbnailUrl;
  final String message;
  final List<String> tags;
}

/// Turns "Orange, #sleepy" into `[orange, sleepy]`.
List<String> parseTags(String input) => input
    .toLowerCase()
    .split(RegExp(r'[\s,#]+'))
    .where((tag) => tag.isNotEmpty)
    .toSet()
    .take(10)
    .toList();
