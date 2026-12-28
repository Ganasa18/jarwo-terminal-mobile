import 'package:jarwo_terminal_mobile/bloc/photos/photos_state.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/photos/photos_repository.dart';

/// Reads the phone's photos page by page while the strip is scrolled, and
/// keeps which ones were tapped, at most [room].
class PhotosCubit extends SafeCubit<PhotosState> {
  PhotosCubit(this._photos, {required this.room}) : super(const PhotosState());

  static const pageSize = 60;

  final PhotosRepository _photos;
  final int room;
  int _request = 0;

  Future<void> load() => _use(_photos.access);

  /// After Android's settings or its photo chooser: what is allowed may have
  /// changed while the app was away.
  Future<void> refresh() async {
    final before = state.access;
    if (before == null || before == PhotoAccess.all) return;
    final now = await _read(_photos.access);
    // Android reports a lasting refusal only when asked for permission.
    if (now == PhotoAccess.none) return;
    await _show(now);
  }

  /// Asks for the photos, or opens the settings where only those help.
  Future<void> allow() => state.access == PhotoAccess.blocked
      ? _photos.openSettings()
      : _use(_photos.ask);

  void toggle(int id) {
    final picked = [...state.picked];
    if (!picked.remove(id)) {
      if (picked.length >= room) return;
      picked.add(id);
    }
    emit(state.copyWith(picked: picked));
  }

  /// The next, older photos.
  Future<void> more() async {
    if (!state.readable || state.loading || state.end) return;
    await _page(state.photos);
  }

  Future<void> _use(Future<PhotoAccess> Function() access) async =>
      _show(await _read(access));

  /// The strip is an extra: when Android cannot answer, the gallery button
  /// and the camera are still there.
  Future<PhotoAccess> _read(Future<PhotoAccess> Function() access) async {
    try {
      return await access();
    } on Object {
      return PhotoAccess.none;
    }
  }

  Future<void> _show(PhotoAccess access) async {
    emit(state.copyWith(access: access));
    if (state.readable) await _page(const []);
  }

  Future<void> _page(List<int> known) async {
    final request = ++_request;
    emit(state.copyWith(loading: true));
    var page = const <int>[], end = true;
    try {
      page = await _photos.page(known.length, pageSize);
      end = page.length < pageSize;
    } on Object {
      // Nothing more to show; what is there stays.
    }
    if (request != _request) return;
    // A photo taken meanwhile moves the others one place on.
    final photos = {...known, ...page}.toList();
    emit(
      state.copyWith(
        photos: photos,
        picked: known.isEmpty
            ? [...state.picked.where(photos.contains)]
            : state.picked,
        loading: false,
        end: end,
      ),
    );
  }
}
