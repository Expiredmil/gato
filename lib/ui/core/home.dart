import 'package:gato/data/repository/auth_repository.dart';
import 'package:gato/data/repository/photo_repository.dart';
import 'package:gato/domain/models/photo.dart';
import 'package:gato/ui/auth/sign_in_page.dart';
import 'package:gato/ui/photos/add_photo_page.dart';
import 'package:gato/ui/photos/photo_page.dart';
import 'package:gato/ui/core/home_view_model.dart';
import 'package:material_ui/material_ui.dart';

class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.authRepository,
    required this.photoRepository,
  });

  final AuthRepository authRepository;
  final PhotoRepository photoRepository;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final _scroll = ScrollController();
  late final _viewModel = HomeViewModel(
    widget.authRepository,
    widget.photoRepository,
  );

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_loadMoreNearEnd);
    _viewModel.addListener(_fillView);
    _viewModel.loadMore();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _loadMoreNearEnd() {
    if (_viewModel.error == null && _scroll.position.extentAfter < 600) {
      _viewModel.loadMore();
    }
  }

  /// On a large screen the first page may not fill the view.
  void _fillView() {
    if (_viewModel.isLoading || _viewModel.error != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _loadMoreNearEnd();
    });
  }

  Future<bool> _openSignIn() async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SignInPage(repository: widget.authRepository),
      ),
    );
    if (mounted) setState(() {});
    return signedIn ?? false;
  }

  Future<void> _addPhoto() async {
    if (!_viewModel.isSignedIn && !await _openSignIn()) return;
    if (!mounted) return;
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddPhotoPage(repository: widget.photoRepository),
      ),
    );
    if (added == true && mounted) await _viewModel.refresh();
  }

  Future<void> _openPhoto(Photo photo) async {
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            PhotoPage(repository: widget.photoRepository, photo: photo),
      ),
    );
    if (deleted == true && mounted) await _viewModel.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => _buildPage(),
  );

  Widget _buildPage() {
    final photos = _viewModel.photos;
    final signedIn = _viewModel.isSignedIn;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          "Gato",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _viewModel.refresh,
          ),
          IconButton(
            tooltip: signedIn ? 'Sign out' : 'Sign in',
            icon: Icon(signedIn ? Icons.logout : Icons.login),
            onPressed: signedIn ? _viewModel.signOut : _openSignIn,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _viewModel.refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(8),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: photos.length,
                itemBuilder: (_, index) => _PhotoTile(
                  photo: photos[index],
                  onTap: () => _openPhoto(photos[index]),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildFooter()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addPhoto,
        tooltip: 'Add a photo',
        child: const Icon(Icons.add_a_photo),
      ),
    );
  }

  Widget _buildFooter() {
    final error = _viewModel.error;
    final Widget child;
    if (_viewModel.isLoading) {
      child = const CircularProgressIndicator();
    } else if (error != null) {
      child = Column(
        children: [
          Text(error),
          TextButton(
            onPressed: _viewModel.loadMore,
            child: const Text('Try again'),
          ),
        ],
      );
    } else if (_viewModel.photos.isEmpty) {
      child = const Text('No photos yet. Add the first one!');
    } else {
      child = const SizedBox(height: 56); // Keeps the button off the last row.
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(child: child),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo, required this.onTap});

  final Photo photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(12),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: InkWell(
        onTap: onTap,
        child: Image.network(
          photo.thumbnailUrl,
          fit: BoxFit.cover,
          semanticLabel: photo.message.isEmpty ? 'Photo' : photo.message,
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
        ),
      ),
    );
  }
}
