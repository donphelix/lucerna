import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/library/data/device/platform_opened_book_source.dart';
import 'package:lucerna/features/library/domain/models/picked_file.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(PlatformOpenedBookSource.channelName);
  const codec = StandardMethodCodec();
  final bookBytes = Uint8List.fromList([1, 2, 3]);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<Map<String, Object>?> waitingBooks;
  late List<PickedFile> openedBooks;
  late List<Object> readFailures;
  late StreamSubscription<PickedFile> subscription;

  Map<String, Object> waitingBook(String name) => {
    PlatformOpenedBookSource.nameKey: name,
    PlatformOpenedBookSource.bytesKey: bookBytes,
  };

  void answerTakeOpenedBook(Future<Object?> Function() answer) =>
      messenger.setMockMethodCallHandler(channel, (call) {
        expect(call.method, PlatformOpenedBookSource.takeOpenedBookMethod);
        return answer();
      });

  void listen() {
    subscription = const PlatformOpenedBookSource().openedBooks.listen(
      openedBooks.add,
      onError: readFailures.add,
    );
  }

  Future<void> platformSaysBookOpened() async {
    await messenger.handlePlatformMessage(
      PlatformOpenedBookSource.channelName,
      codec.encodeMethodCall(
        const MethodCall(PlatformOpenedBookSource.bookOpenedMethod),
      ),
      (_) {},
    );
    await pumpEventQueue();
  }

  setUp(() {
    waitingBooks = [];
    openedBooks = [];
    readFailures = [];
    answerTakeOpenedBook(
      () async => waitingBooks.isEmpty ? null : waitingBooks.removeAt(0),
    );
  });

  tearDown(() async {
    await subscription.cancel();
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('delivers the book the app was launched with', () async {
    waitingBooks.add(waitingBook('walden.epub'));

    listen();
    await pumpEventQueue();

    expect(openedBooks.single.name, 'walden.epub');
    expect(openedBooks.single.bytes, bookBytes);
  });

  test('delivers nothing when the app was launched normally', () async {
    listen();
    await pumpEventQueue();

    expect(openedBooks, isEmpty);
    expect(readFailures, isEmpty);
  });

  test('delivers a book opened while the app is running', () async {
    listen();
    await pumpEventQueue();

    waitingBooks.add(waitingBook('walden.epub'));
    await platformSaysBookOpened();

    expect(openedBooks.single.name, 'walden.epub');
  });

  test('reports a book that could not be read', () async {
    answerTakeOpenedBook(
      () async => throw PlatformException(code: 'read_failed'),
    );

    listen();
    await pumpEventQueue();

    expect(openedBooks, isEmpty);
    expect(readFailures.single, isA<PlatformException>());
  });

  test('delivers nothing on platforms without open with', () async {
    messenger.setMockMethodCallHandler(channel, null);

    listen();
    await pumpEventQueue();

    expect(openedBooks, isEmpty);
    expect(readFailures, isEmpty);
  });
}
