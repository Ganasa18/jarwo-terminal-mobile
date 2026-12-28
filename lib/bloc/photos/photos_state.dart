import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/photos/photos_repository.dart';

part 'photos_state.freezed.dart';

/// The strip of recent photos in the + sheet.
@Freezed(equal: false, makeCollectionsUnmodifiable: false)
abstract class PhotosState with _$PhotosState {
  const factory PhotosState({
    /// Null until Android has answered.
    PhotoAccess? access,
    @Default(<int>[]) List<int> photos,

    /// In the order they were tapped, which is the order they are sent in.
    @Default(<int>[]) List<int> picked,
    @Default(false) bool loading,

    /// The oldest photo is in [photos].
    @Default(false) bool end,
  }) = _PhotosState;

  const PhotosState._();

  bool get readable => access == PhotoAccess.all || access == PhotoAccess.some;
}
