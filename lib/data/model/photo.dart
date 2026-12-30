import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Shrinks a photo and re-encodes it as a JPEG without metadata, so the GPS
/// location a phone stores in its photos is never uploaded.
Future<Uint8List> preparePhoto(Uint8List bytes) =>
    compute(preparePhotoSync, bytes);

@visibleForTesting
Uint8List preparePhotoSync(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Unsupported image format');
  }

  // Apply the EXIF rotation to the pixels before dropping the EXIF data.
  var photo = img.bakeOrientation(decoded);
  const maxSide = 2048;
  if (photo.width > maxSide || photo.height > maxSide) {
    photo = photo.width >= photo.height
        ? img.copyResize(photo, width: maxSide)
        : img.copyResize(photo, height: maxSide);
  }
  photo.exif = img.ExifData();
  return img.encodeJpg(photo, quality: 85);
}
