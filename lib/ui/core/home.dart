import 'package:gato/data/model/cat.dart';
import 'package:gato/data/repository/cat_repository.dart';
import 'package:gato/ui/auth/sign_in_page.dart';
import 'package:gato/ui/cats/add_cat_page.dart';
import 'package:gato/ui/cats/cat_page.dart';
import 'package:material_ui/material_ui.dart';

class Home extends StatefulWidget {
  const Home({super.key, required this.repository});

  final CatRepository repository;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final _scroll = ScrollController();
  List<Cat> _cats = [];
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  /// Increases on every refresh so results of older requests are ignored.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_error == null && _scroll.position.extentAfter < 600) _loadMore();
    });
    _loadMore();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    _generation++;
    _nextPage = 1;
    _hasMore = true;
    _loading = false;
    return _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    final page = _nextPage;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final cats = await widget.repository.fetchCats(page);
      if (!mounted || generation != _generation) return;
      setState(() {
        // A new post shifts the pages, so skip cats that are already shown.
        final shown = page == 1 ? <Cat>[] : _cats;
        final ids = {for (final cat in shown) cat.id};
        _cats = [...shown, ...cats.where((cat) => !ids.contains(cat.id))];
        _nextPage = page + 1;
        _hasMore = cats.length == CatRepository.pageSize;
        _loading = false;
      });
      // On a large screen the first page may not fill the view.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _scroll.hasClients &&
            _scroll.position.extentAfter < 600) {
          _loadMore();
        }
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = describeError(error);
        _loading = false;
      });
    }
  }

  Future<bool> _openSignIn() async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SignInPage(repository: widget.repository),
      ),
    );
    if (mounted) setState(() {});
    return signedIn ?? false;
  }

  Future<void> _addCat() async {
    if (!widget.repository.isSignedIn && !await _openSignIn()) return;
    if (!mounted) return;
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddCatPage(repository: widget.repository),
      ),
    );
    if (added == true && mounted) await _refresh();
  }

  Future<void> _openCat(Cat cat) async {
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CatPage(repository: widget.repository, cat: cat),
      ),
    );
    if (deleted == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = widget.repository.isSignedIn;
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
            onPressed: _refresh,
          ),
          IconButton(
            tooltip: signedIn ? 'Sign out' : 'Sign in',
            icon: Icon(signedIn ? Icons.logout : Icons.login),
            onPressed: signedIn
                ? () => setState(widget.repository.signOut)
                : _openSignIn,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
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
                itemCount: _cats.length,
                itemBuilder: (_, index) => _CatTile(
                  cat: _cats[index],
                  onTap: () => _openCat(_cats[index]),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildFooter()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addCat,
        tooltip: 'Add a cat',
        child: const Icon(Icons.add_a_photo),
      ),
    );
  }

  Widget _buildFooter() {
    final Widget child;
    if (_loading) {
      child = const CircularProgressIndicator();
    } else if (_error != null) {
      child = Column(
        children: [
          Text(_error!),
          TextButton(onPressed: _loadMore, child: const Text('Try again')),
        ],
      );
    } else if (_cats.isEmpty) {
      child = const Text('No cats yet. Add the first one!');
    } else {
      child = const SizedBox(height: 56); // Keeps the button off the last row.
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(child: child),
    );
  }
}

class _CatTile extends StatelessWidget {
  const _CatTile({required this.cat, required this.onTap});

  final Cat cat;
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
          cat.thumbnailUrl,
          fit: BoxFit.cover,
          semanticLabel: cat.message.isEmpty ? 'Cat photo' : cat.message,
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
        ),
      ),
    );
  }
}
