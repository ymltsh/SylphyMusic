import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/services/sources.dart';

class PageAdapter extends MusicAdapter {
  PageAdapter(super.profile, this.pages, {this.onClose});
  final Stream<List<Track>> Function() pages;
  final void Function()? onClose;
  @override
  Stream<List<Track>> libraryPages() => pages();
  @override
  Future<List<Track>> fetchLibrary() =>
      throw StateError('Unbounded API must not be used');
  @override
  void close() => onClose?.call();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class PageFactory extends AdapterFactory {
  PageFactory(this.adapter) : super(const AuthVault());
  final PageAdapter adapter;
  @override
  MusicAdapter create(SourceProfile source) => adapter;
}
