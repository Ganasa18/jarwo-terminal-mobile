import 'dart:async';
import 'dart:typed_data';

import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/ui_manifest.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';

/// The screens of a blueprint's design. The PC draws them one by one; those
/// that are ready show meanwhile.
class DesignScreensCubit extends SafeCubit<LoadState<UiManifest>> {
  DesignScreensCubit(this._pipeline, {required this.root, required this.name})
    : super(const LoadState.loading());

  final PipelineRepository _pipeline;
  final String root, name;
  final _images = <String, Future<Uint8List?>>{};

  /// Asks until the PC has drawn every screen.
  Future<void> watch() async {
    while (!isClosed) {
      try {
        final next = await _pipeline.uiManifest(root, name);
        emit(LoadState.ready(next));
        if (!next.drawing) return;
      } on Object catch (error) {
        // Lost halfway: what is shown stays, and it asks again.
        if (state is! Ready<UiManifest>) {
          emit(LoadState.failed(error));
          return;
        }
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }

  /// A screen's picture, fetched once.
  Future<Uint8List?> image(String path) =>
      _images[path] ??= _pipeline.image(path);
}
