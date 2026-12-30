import 'dart:typed_data';

import 'package:gato/data/model/cat.dart';
import 'package:gato/data/repository/cat_repository.dart';
import 'package:gato/data/model/photo.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Picks and posts a photo. Pops with `true` once it is posted.
class AddCatPage extends StatefulWidget {
  const AddCatPage({super.key, required this.repository});

  final CatRepository repository;

  @override
  State<AddCatPage> createState() => _AddCatPageState();
}

class _AddCatPageState extends State<AddCatPage> {
  final _message = TextEditingController();
  final _tags = TextEditingController();
  Uint8List? _photo;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    _tags.dispose();
    super.dispose();
  }

  /// Runs [action], showing progress and any error it throws.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick() => _run(() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    if (file == null) return;
    final photo = await preparePhoto(await file.readAsBytes());
    if (mounted) setState(() => _photo = photo);
  });

  Future<void> _post() => _run(() async {
    await widget.repository.addCat(
      jpeg: _photo!,
      message: _message.text.trim(),
      tags: parseTags(_tags.text),
    );
    if (mounted) Navigator.of(context).pop(true);
  });

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      appBar: AppBar(title: const Text('Add a cat')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (photo != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(photo, height: 300, fit: BoxFit.cover),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.photo_library),
                label: Text(photo == null ? 'Choose a photo' : 'Change photo'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _message,
                decoration: const InputDecoration(labelText: 'Message'),
                maxLength: 500,
                maxLines: null,
              ),
              TextField(
                controller: _tags,
                decoration: const InputDecoration(
                  labelText: 'Tags',
                  hintText: 'orange, sleepy',
                ),
                maxLength: 200,
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy || photo == null ? null : _post,
                child: Text(_busy ? 'Please wait...' : 'Post for everyone'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
