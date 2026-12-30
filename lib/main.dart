import 'package:gato/data/repository/cat_repository.dart';
import 'package:gato/ui/core/home.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MyApp(repository: await CatRepository.open()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.repository});

  final CatRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gato',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: Home(repository: repository),
    );
  }
}
