import 'package:flutter/foundation.dart';
import 'package:gato/data/repository/auth_repository.dart';
import 'package:gato/data/repository/photo_repository.dart';
import 'package:gato/data/services/pocketbase.dart';
import 'package:gato/domain/models/photo.dart';

/// State and logic of the home page: the paged list of photos and the session.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._authRepository, this._photoRepository);

  final AuthRepository _authRepository;
  final PhotoRepository _photoRepository;

  List<Photo> _photos = const [];
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  /// Increases on every refresh so results of older requests are ignored.
  int _generation = 0;

  List<Photo> get photos => _photos;
  bool get isLoading => _loading;
  String? get error => _error;
  bool get isSignedIn => _authRepository.isSignedIn;

  void signOut() {
    _authRepository.signOut();
    notifyListeners();
  }

  Future<void> refresh() {
    _generation++;
    _nextPage = 1;
    _hasMore = true;
    _loading = false;
    return loadMore();
  }

  Future<void> loadMore() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    final page = _nextPage;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final photos = await _photoRepository.fetchPhotos(page);
      if (generation != _generation) return;
      // A new post shifts the pages, so skip photos that are already shown.
      final shown = page == 1 ? const <Photo>[] : _photos;
      final ids = {for (final photo in shown) photo.id};
      _photos = [...shown, ...photos.where((photo) => !ids.contains(photo.id))];
      _nextPage = page + 1;
      _hasMore = photos.length == PhotoRepository.pageSize;
    } catch (error) {
      if (generation != _generation) return;
      _error = describeError(error);
    }
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++; // Ignore requests that are still running.
    super.dispose();
  }
}
