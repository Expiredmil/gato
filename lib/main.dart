import 'package:gato/data/repository/auth_repository.dart';
import 'package:gato/data/repository/photo_repository.dart';
import 'package:gato/data/services/pocketbase.dart';
import 'package:gato/ui/core/home.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final pb = await openPocketBase();
  runApp(
    MyApp(
      authRepository: AuthRepository(pb),
      photoRepository: PhotoRepository(pb),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.authRepository,
    required this.photoRepository,
  });

  final AuthRepository authRepository;
  final PhotoRepository photoRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gato',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: Home(
        authRepository: authRepository,
        photoRepository: photoRepository,
      ),
    );
  }
}
