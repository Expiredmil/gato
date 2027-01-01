import 'dart:typed_data';

import 'package:gato/domain/models/photo.dart';
import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';

/// Reads, posts and deletes photos on the server.
class PhotoRepository {
  PhotoRepository(this._pb);

  static const pageSize = 30;

  final PocketBase _pb;

  bool isOwner(Photo photo) =>
      _pb.authStore.isValid && _pb.authStore.record?.id == photo.ownerId;

  /// Returns one page of photos, newest first. Pages start at 1.
  Future<List<Photo>> fetchPhotos(int page) async {
    final result = await _pb
        .collection('photos')
        .getList(
          page: page,
          perPage: pageSize,
          skipTotal: true,
          sort: '-created,-id',
        );
    return [for (final record in result.items) _photoFromRecord(record)];
  }

  Photo _photoFromRecord(RecordModel record) {
    final file = record.getStringValue('photo');
    final tags = record.data['tags'];
    return Photo(
      id: record.id,
      ownerId: record.getStringValue('owner'),
      imageUrl: _pb.files.getURL(record, file).toString(),
      thumbnailUrl: _pb.files.getURL(record, file, thumb: '400x400').toString(),
      message: record.getStringValue('message'),
      // The server accepts any JSON here, so ignore anything unexpected.
      tags: tags is List ? tags.whereType<String>().toList() : const [],
      date: DateTime.parse(record.getStringValue('created')).toLocal(),
    );
  }

  Future<void> addPhoto({
    required Uint8List jpeg,
    required String message,
    required List<String> tags,
  }) => _pb
      .collection('photos')
      .create(
        body: {
          'owner': _pb.authStore.record!.id,
          'message': message,
          'tags': tags,
        },
        files: [
          http.MultipartFile.fromBytes('photo', jpeg, filename: 'photo.jpg'),
        ],
      );

  Future<void> deletePhoto(Photo photo) =>
      _pb.collection('photos').delete(photo.id);
}
