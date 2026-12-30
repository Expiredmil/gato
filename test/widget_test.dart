import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gato/data/model/cat.dart';
import 'package:gato/data/repository/cat_repository.dart';
import 'package:gato/data/model/photo.dart';
import 'package:gato/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pocketbase/pocketbase.dart';

CatRepository repositoryReturning(int status, Object body) => CatRepository(
  PocketBase(
    'http://localhost',
    httpClientFactory: () => MockClient(
      (_) async => http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json'},
      ),
    ),
  ),
);

void main() {
  testWidgets('shows a hint when there are no cats', (tester) async {
    final repository = repositoryReturning(200, {'items': <Object>[]});
    await tester.pumpWidget(MyApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('No cats yet. Add the first one!'), findsOneWidget);
  });

  testWidgets('shows server errors', (tester) async {
    final repository = repositoryReturning(500, {'message': 'Broken'});
    await tester.pumpWidget(MyApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('Broken'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('asks visitors to sign in before posting', (tester) async {
    final repository = repositoryReturning(200, {'items': <Object>[]});
    await tester.pumpWidget(MyApp(repository: repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_a_photo));
    await tester.pumpAndSettle();
    expect(find.text('Email'), findsOneWidget);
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
