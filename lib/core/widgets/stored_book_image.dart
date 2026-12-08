import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'package:lucerna/core/books/interfaces/book_content_store.dart';

@immutable
class StoredBookImage extends ImageProvider<StoredBookImage> {
  const StoredBookImage(
    this._store, {
    required this.bookId,
    required this.filePath,
  });

  final BookContentStore _store;
  final String bookId;
  final String filePath;

  @override
  Future<StoredBookImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<StoredBookImage>(this);

  @override
  ImageStreamCompleter loadImage(
    StoredBookImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_load(decode));

  Future<ImageInfo> _load(ImageDecoderCallback decode) async {
    final Uint8List? imageBytes = await _store.read(bookId, filePath);
    if (imageBytes == null) {
      throw StateError('$filePath is not in book $bookId');
    }
    final Codec codec = await decode(
      await ImmutableBuffer.fromUint8List(imageBytes),
    );
    final FrameInfo frame = await codec.getNextFrame();
    return ImageInfo(image: frame.image);
  }

  @override
  bool operator ==(Object other) =>
      other is StoredBookImage &&
      identical(other._store, _store) &&
      other.bookId == bookId &&
      other.filePath == filePath;

  @override
  int get hashCode => Object.hash(_store, bookId, filePath);
}
