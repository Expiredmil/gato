import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gato/data/repository/auth_repository.dart';
import 'package:gato/data/repository/photo_repository.dart';
import 'package:gato/data/model/prepare_photo.dart';
import 'package:gato/domain/models/photo.dart';
import 'package:gato/main.dart';
import 'package:gato/ui/core/home_view_model.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pocketbase/pocketbase.dart';

PocketBase serverReturning(int status, Object body) => PocketBase(
  'http://localhost',
  httpClientFactory: () => MockClient(
    (_) async => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    ),
  ),
);

MyApp appUsing(PocketBase pb) => MyApp(
  authRepository: AuthRepository(pb),
  photoRepository: PhotoRepository(pb),
);

HomeViewModel viewModelUsing(PocketBase pb) =>
    HomeViewModel(AuthRepository(pb), PhotoRepository(pb));

void main() {
  testWidgets('shows a hint when there are no photos', (tester) async {
    final pb = serverReturning(200, {'items': <Object>[]});
    await tester.pumpWidget(appUsing(pb));
    await tester.pumpAndSettle();
    expect(find.text('No photos yet. Add the first one!'), findsOneWidget);
  });

  testWidgets('shows server errors', (tester) async {
    final pb = serverReturning(500, {'message': 'Broken'});
    await tester.pumpWidget(appUsing(pb));
    await tester.pumpAndSettle();
    expect(find.text('Broken'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('asks visitors to sign in before posting', (tester) async {
    final pb = serverReturning(200, {'items': <Object>[]});
    await tester.pumpWidget(appUsing(pb));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_a_photo));
    await tester.pumpAndSettle();
    expect(find.text('Email'), findsOneWidget);
  });

  test('HomeViewModel maps records and skips repeated photos', () async {
    Map<String, Object> record(int id) => {
      'id': 'photo$id',
      'collectionId': 'photos',
      'owner': 'me',
      'photo': 'photo.jpg',
      'created': '2027-01-01 12:00:00.000Z',
      'message': 'Hi',
      'tags': ['orange', 7],
    };
    // Every page returns the same full page, as if all photos had shifted.
    final viewModel = viewModelUsing(
      serverReturning(200, {
        'items': [for (var i = 0; i < PhotoRepository.pageSize; i++) record(i)],
      }),
    );
    addTearDown(viewModel.dispose);

    await viewModel.loadMore();
    await viewModel.loadMore();

    expect(viewModel.error, isNull);
    expect(viewModel.isLoading, isFalse);
    expect(viewModel.photos, hasLength(PhotoRepository.pageSize));
    expect(viewModel.photos.first.tags, ['orange']);
    expect(viewModel.photos.first.thumbnailUrl, contains('thumb=400x400'));
  });

  test('HomeViewModel ignores results after it is disposed', () async {
    final viewModel = viewModelUsing(
      serverReturning(200, {'items': <Object>[]}),
    );
    final loading = viewModel.loadMore();
    viewModel.dispose();
    await loading; // Would throw if it notified its listeners.
  });

  test('signing in and out updates the user for both repositories', () async {
    // A token is valid if its payload expires in the future.
    final payload = base64Url.encode(utf8.encode('{"exp": 99999999999}'));
    final pb = serverReturning(200, {
      'token': 'header.$payload.signature',
      'record': {
        'id': 'me',
        'email': 'me@example.com',
        'name': 'Me',
        'created': '2027-01-01 12:00:00.000Z',
      },
    });
    final auth = AuthRepository(pb);
    final photos = PhotoRepository(pb);
    final photo = Photo(
      id: 'photo1',
      ownerId: 'me',
      imageUrl: '',
      thumbnailUrl: '',
      message: '',
      tags: const [],
      date: DateTime(2027),
    );
    expect(auth.currentUser, isNull);

    await auth.signIn('me@example.com', 'password');
    expect(auth.currentUser?.id, 'me');
    expect(auth.currentUser?.email, 'me@example.com');
    expect(auth.currentUser?.name, 'Me');
    expect(auth.currentUser?.joined.toUtc(), DateTime.utc(2027, 1, 1, 12));
    expect(photos.isOwner(photo), isTrue);

    auth.signOut();
    expect(auth.currentUser, isNull);
    expect(photos.isOwner(photo), isFalse);
  });

  test('parseTags cleans up and removes duplicates', () {
    expect(parseTags('Orange, #sleepy  orange'), ['orange', 'sleepy']);
    expect(parseTags(' , '), isEmpty);
  });

  test('preparePhoto removes location data and applies rotation', () {
    final original = img.Image(width: 40, height: 20);
    original.exif.imageIfd.orientation = 6; // Rotated by 90 degrees.
    original.exif.gpsIfd[0x0001] = img.IfdValueAscii('N'); // GPSLatitudeRef
    final input = img.encodeJpg(original);
    expect(img.decodeJpg(input)!.exif.gpsIfd.isEmpty, isFalse);

    final result = img.decodeJpg(preparePhotoSync(input))!;
    expect(result.exif.gpsIfd.isEmpty, isTrue);
    expect((result.width, result.height), (20, 40));
  });
}
