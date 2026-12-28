import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pc_folder.dart';

part 'folder_state.freezed.dart';

/// Where the folder picker is, and what it lists there.
@Freezed(equal: false, makeCollectionsUnmodifiable: false)
abstract class FolderState with _$FolderState {
  const factory FolderState({
    /// The folders walked into, from a workspace down; empty at the top.
    @Default(<PcFolder>[]) List<PcFolder> trail,
    @Default(<PcFolder>[]) List<PcFolder> items,
    @Default(false) bool loading,
    Object? error,
  }) = _FolderState;

  const FolderState._();

  PcFolder? get here => trail.lastOrNull;
}
