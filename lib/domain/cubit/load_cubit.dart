import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';

part 'load_cubit.freezed.dart';

/// One thing read from the PC: on its way, here, or why not.
@Freezed(makeCollectionsUnmodifiable: false)
sealed class LoadState<T> with _$LoadState<T> {
  const factory LoadState.loading() = Loading<T>;
  const factory LoadState.ready(T data) = Ready<T>;
  const factory LoadState.failed(Object error) = Failed<T>;
}

/// Reads one thing when it is made and again on [load].
abstract class LoadCubit<T> extends SafeCubit<LoadState<T>> {
  LoadCubit() : super(LoadState<T>.loading());

  int _generation = 0;

  /// The question itself; called once per [load].
  Future<T> fetch();

  /// Asks again. Only the newest question's answer counts.
  /// [quiet]: what is there stays while the PC answers, also when it fails.
  Future<void> load({bool quiet = false}) async {
    final generation = ++_generation;
    final keep = quiet && state is Ready<T>;
    if (!keep) emit(LoadState<T>.loading());
    try {
      final data = await fetch();
      if (generation == _generation) emit(LoadState<T>.ready(data));
    } on Object catch (error) {
      if (generation == _generation && !keep) {
        emit(LoadState<T>.failed(error));
      }
    }
  }
}
