import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/photos/photos_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/photos/photos_state.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/photos/photos_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// The camera, then the phone's photos from newest to oldest in one row that
/// loads on while it is scrolled. Tapped photos get their number in order.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({
    super.key,
    required this.cubit,
    required this.state,
    required this.photos,
    required this.onCamera,
  });

  final PhotosCubit cubit;
  final PhotosState state;
  final PhotosRepository photos;
  final VoidCallback onCamera;

  static const _side = 112.0, _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final camera = _Tile(
      width: 84,
      onTap: onCamera,
      child: Icon(
        Icons.photo_camera_outlined,
        size: 28,
        color: Theme.of(context).colorScheme.onSurface,
        semanticLabel: context.uiText('Kamera', 'Camera'),
      ),
    );
    if (state.access != null && (!state.readable || _empty)) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              camera,
              const SizedBox(width: _gap),
              Expanded(child: _empty ? _nothing(context) : _allow(context)),
            ],
          ),
        ),
      );
    }
    final some = state.access == PhotoAccess.some;
    return SizedBox(
      height: _side,
      child: NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          if (scroll.metrics.extentAfter < _side * 12) unawaited(cubit.more());
          return false;
        },
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: 1 + state.photos.length + (some ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(width: _gap),
          itemBuilder: (context, i) {
            if (i == 0) return camera;
            if (i > state.photos.length) return _others(context);
            final id = state.photos[i - 1];
            final number = state.picked.indexOf(id) + 1;
            return _Photo(
              key: ValueKey(id),
              image: PhonePhoto(
                photos,
                id,
                (_side * MediaQuery.devicePixelRatioOf(context)).round(),
              ),
              label: context.uiText('Foto $i', 'Photo $i'),
              number: number,
              onTap: number > 0 || state.picked.length < cubit.room
                  ? () => cubit.toggle(id)
                  : null,
            );
          },
        ),
      ),
    );
  }

  bool get _empty => state.readable && state.end && state.photos.isEmpty;

  Widget _allow(BuildContext context) {
    final blocked = state.access == PhotoAccess.blocked;
    return _Tile(
      onTap: () => unawaited(cubit.allow()),
      child: _Words(
        icon: blocked ? Icons.settings_outlined : Icons.photo_library_outlined,
        title: blocked
            ? context.uiText('Buka setelan izin', 'Open permission settings')
            : context.uiText('Tampilkan foto di sini', 'Show photos here'),
        text: blocked
            ? context.uiText(
                'Izinkan Foto untuk Jarwo Terminal.',
                'Allow Photos for Jarwo Terminal.',
              )
            : context.uiText(
                'Android akan meminta izinmu.',
                'Android will ask for permission.',
              ),
      ),
    );
  }

  Widget _nothing(BuildContext context) {
    final some = state.access == PhotoAccess.some;
    return _Tile(
      onTap: some ? () => unawaited(cubit.allow()) : null,
      child: _Words(
        icon: Icons.image_not_supported_outlined,
        title: context.uiText('Belum ada foto', 'No photos yet'),
        text: some
            ? context.uiText(
                'Ketuk untuk memilih foto yang boleh dilihat.',
                'Tap to choose which photos can be seen.',
              )
            : '',
      ),
    );
  }

  /// The owner allowed only some photos: Android's chooser adds others.
  Widget _others(BuildContext context) => _Tile(
    width: _side,
    onTap: () => unawaited(cubit.allow()),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.add_photo_alternate_outlined),
        const SizedBox(height: 6),
        Flexible(
          child: Text(
            context.uiText('Izinkan foto lain', 'Allow more photos'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class _Words extends StatelessWidget {
  const _Words({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title, text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: scheme.onSurface),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (text.isNotEmpty)
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.onTap, required this.child, this.width});

  final double? width;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        width: width,
        constraints: const BoxConstraints(minHeight: PhotoStrip._side),
        alignment: width == null ? null : Alignment.center,
        padding: const EdgeInsets.all(12),
        child: child,
      ),
    ),
  );
}

class _Photo extends StatelessWidget {
  const _Photo({
    super.key,
    required this.image,
    required this.label,
    required this.number,
    required this.onTap,
  });

  final ImageProvider image;
  final String label;

  /// Its place among the picked ones, from 1; 0 is not picked.
  final int number;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final picked = number > 0;
    return Semantics(
      button: true,
      selected: picked,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: PhotoStrip._side,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(18),
          ),
          foregroundDecoration: BoxDecoration(
            border: Border.all(
              color: picked ? scheme.primary : scheme.outlineVariant,
              width: picked ? 3 : 1,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(
                image: image,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => Icon(
                  Icons.broken_image_outlined,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (picked) const ColoredBox(color: Color(0x66000000)),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: picked ? scheme.primary : const Color(0x55000000),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: picked
                      ? Text(
                          '$number',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimary,
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small version of a photo on this phone. Flutter's image cache keeps the
/// ones in sight and drops old ones, however far the strip is scrolled.
@immutable
class PhonePhoto extends ImageProvider<PhonePhoto> {
  const PhonePhoto(this.photos, this.id, this.size);

  final PhotosRepository photos;
  final int id, size;

  @override
  Future<PhonePhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(PhonePhoto key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async => decode(
    await ui.ImmutableBuffer.fromUint8List(await photos.thumbnail(id, size)),
  );

  @override
  bool operator ==(Object other) =>
      other is PhonePhoto && other.id == id && other.size == size;

  @override
  int get hashCode => Object.hash(id, size);
}
