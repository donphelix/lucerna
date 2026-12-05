import 'dart:async';

import 'package:flutter/services.dart';

import 'package:lucerna/features/library/domain/interfaces/opened_book_source.dart';
import 'package:lucerna/features/library/domain/models/picked_file.dart';

class PlatformOpenedBookSource implements OpenedBookSource {
  const PlatformOpenedBookSource([
    this._channel = const MethodChannel(channelName),
  ]);

  static const channelName = 'lucerna/opened_books';
  static const bookOpenedMethod = 'bookOpened';
  static const takeOpenedBookMethod = 'takeOpenedBook';
  static const nameKey = 'name';
  static const bytesKey = 'bytes';

  final MethodChannel _channel;

  @override
  Stream<PickedFile> get openedBooks {
    late final StreamController<PickedFile> openedBookStream;
    Future<void> deliverWaitingBook() async {
      try {
        final openedBook = await _takeWaitingBook();
        if (openedBook != null) {
          openedBookStream.add(openedBook);
        }
      } on MissingPluginException {
        return _platformCannotOpenBooksWithLucerna();
      } on PlatformException catch (readFailure, stackTrace) {
        openedBookStream.addError(readFailure, stackTrace);
      }
    }

    openedBookStream = StreamController<PickedFile>(
      onListen: () {
        _channel.setMethodCallHandler((call) async {
          if (call.method == bookOpenedMethod) {
            await deliverWaitingBook();
          }
        });
        deliverWaitingBook();
      },
      onCancel: () => _channel.setMethodCallHandler(null),
    );
    return openedBookStream.stream;
  }

  Future<PickedFile?> _takeWaitingBook() async {
    final openedBook = await _channel.invokeMapMethod<String, Object?>(
      takeOpenedBookMethod,
    );
    if (openedBook == null) {
      return null;
    }
    return PickedFile(
      name: openedBook[nameKey]! as String,
      bytes: openedBook[bytesKey]! as Uint8List,
    );
  }

  static void _platformCannotOpenBooksWithLucerna() {}
}
