import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/book_server/book_server.dart';
import 'package:lucerna/core/book_server/reader_assets.dart';
import 'package:lucerna/core/books/device/file_book_content_store.dart';
import 'package:path/path.dart' as path;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const readerAssets = ReaderAssets(
    styleSheet: 'body { margin: 0; }',
    script: 'window.reader = {};',
  );

  late Directory sandboxDirectory;
  late Directory booksDirectory;
  late BookServer bookServer;
  late HttpClient httpClient;

  setUp(() async {
    HttpOverrides.global = null;
    sandboxDirectory = await Directory.systemTemp.createTemp('lucerna_server_');
    booksDirectory = await Directory(path.join(sandboxDirectory.path, 'books'))
        .create();
    final bookDirectory = await Directory(
      path.join(booksDirectory.path, 'walden', 'content'),
    ).create(recursive: true);
    await File(path.join(bookDirectory.path, 'chapter.xhtml')).writeAsString(
      '<html><head></head><body><p>Hello&nbsp;there</p></body></html>',
    );
    await File(path.join(bookDirectory.path, 'cover.png'))
        .writeAsBytes([1, 2, 3]);
    await File(path.join(sandboxDirectory.path, 'secret.txt'))
        .writeAsString('secret');
    bookServer = await BookServer.start(
      FileBookContentStore(booksDirectory),
      readerAssets,
    );
    httpClient = HttpClient();
  });

  tearDown(() async {
    httpClient.close(force: true);
    await bookServer.dispose();
    await sandboxDirectory.delete(recursive: true);
  });

  Future<HttpClientResponse> fetch(String requestPath) async {
    final request = await httpClient.getUrl(
      bookServer.origin.replace(path: requestPath),
    );
    return request.close();
  }

  Future<String> bodyOf(HttpClientResponse response) =>
      response.transform(utf8.decoder).join();

  test('listens on the loopback address', () {
    expect(bookServer.origin.host, InternetAddress.loopbackIPv4.address);
    expect(bookServer.port, isPositive);
    expect(bookServer.bookUri('walden').path, '/walden/');
  });

  test('serves the reader assets', () async {
    final response = await fetch(
      '/${ReaderAssets.urlPathSegment}/${ReaderAssets.styleSheetFileName}',
    );

    expect(response.statusCode, HttpStatus.ok);
    expect(response.headers.contentType?.mimeType, 'text/css');
    expect(await bodyOf(response), readerAssets.styleSheet);
  });

  test('injects the reader assets into chapters and serves malformed XHTML as HTML', () async {
    final response = await fetch('/walden/content/chapter.xhtml');

    expect(response.statusCode, HttpStatus.ok);
    expect(response.headers.contentType?.mimeType, 'text/html');
    expect(await bodyOf(response), contains(ReaderAssets.chapterHeadMarkup));
  });

  test('serves other book files unchanged', () async {
    final response = await fetch('/walden/content/cover.png');

    expect(response.headers.contentType?.mimeType, 'image/png');
    expect(await response.expand((bytes) => bytes).toList(), [1, 2, 3]);
  });

  test('answers not found for missing files and unknown assets', () async {
    final missingFile = await fetch('/walden/content/missing.xhtml');
    final unknownAsset = await fetch(
      '/${ReaderAssets.urlPathSegment}/unknown.js',
    );

    expect(missingFile.statusCode, HttpStatus.notFound);
    expect(unknownAsset.statusCode, HttpStatus.notFound);
  });

  Future<String> sendRawRequestLine(String requestTarget) async {
    final socket = await Socket.connect(
      InternetAddress.loopbackIPv4,
      bookServer.port,
    );
    socket.write('GET $requestTarget HTTP/1.1\r\nHost: localhost\r\n\r\n');
    await socket.flush();
    final statusLine = await socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .first;
    socket.destroy();
    return statusLine;
  }

  test('never serves files outside the books directory', () async {
    final outsideBooks = await sendRawRequestLine('/..%2Fsecret.txt');
    final outsideBook = await sendRawRequestLine(
      '/walden/..%2F..%2Fsecret.txt',
    );

    expect(outsideBooks, contains('${HttpStatus.notFound}'));
    expect(outsideBook, contains('${HttpStatus.notFound}'));
  });

  test('restarts on the same port after its socket was closed', () async {
    final portBeforeStop = bookServer.port;
    await bookServer.stop();

    await bookServer.ensureRunning();

    expect(bookServer.port, portBeforeStop);
    final response = await fetch(
      '/${ReaderAssets.urlPathSegment}/${ReaderAssets.scriptFileName}',
    );
    expect(response.statusCode, HttpStatus.ok);
  });

  test(
    'moves to a new port and announces it when the old one is taken',
    () async {
      final portBeforeStop = bookServer.port;
      await bookServer.stop();
      final portSquatter = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        portBeforeStop,
      );
      addTearDown(portSquatter.close);
      final portChanged = expectLater(bookServer.portChanges, emits(null));

      await bookServer.ensureRunning();

      await portChanged;
      expect(bookServer.port, isNot(portBeforeStop));
    },
  );
}
