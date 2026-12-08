import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'package:lucerna/core/book_server/book_content_server.dart';
import 'package:lucerna/core/book_server/chapter_document.dart';
import 'package:lucerna/core/book_server/content_types.dart';
import 'package:lucerna/core/book_server/reader_assets.dart';
import 'package:lucerna/core/books/interfaces/book_content_store.dart';

class BookServer implements BookContentServer {
  BookServer._(this._bookContent, this._readerAssets);

  static const _anyFreePort = 0;
  static const _bookIdSegmentCount = 1;
  static const _healthCheckConnectionTimeout = Duration(seconds: 1);
  static const _healthCheckResponseTimeout = Duration(seconds: 2);

  final BookContentStore _bookContent;
  final ReaderAssets _readerAssets;
  final _portChanges = StreamController<void>.broadcast();
  late HttpServer _httpServer;
  late int _port;
  late final AppLifecycleListener _appLifecycleListener;

  static Future<BookServer> start(
    BookContentStore bookContent,
    ReaderAssets readerAssets,
  ) async {
    final bookServer = BookServer._(bookContent, readerAssets);
    await bookServer._listenOn(_anyFreePort);
    bookServer._appLifecycleListener = AppLifecycleListener(
      onResume: bookServer.ensureRunning,
    );
    return bookServer;
  }

  int get port => _port;

  @override
  Uri get origin => Uri(
    scheme: 'http',
    host: InternetAddress.loopbackIPv4.address,
    port: port,
  );

  @override
  Uri bookUri(String bookId) => origin.replace(path: '/$bookId/');

  @override
  Stream<void> get portChanges => _portChanges.stream;

  Future<void> ensureRunning() async {
    if (await _isAnswering()) {
      return;
    }
    final previousPort = port;
    await _httpServer
        .close(force: true)
        .onError<SocketException>(_ignoreAlreadyClosedSocket);
    await _restartPreferringPort(previousPort);
  }

  Future<void> stop() => _httpServer.close(force: true);

  Future<void> dispose() async {
    _appLifecycleListener.dispose();
    await stop();
    await _portChanges.close();
  }

  Future<void> _restartPreferringPort(int preferredPort) async {
    try {
      await _listenOn(preferredPort);
    } on SocketException {
      await _listenOn(_anyFreePort);
      _portChanges.add(null);
    }
  }

  Future<void> _listenOn(int portNumber) async {
    _httpServer = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      portNumber,
    );
    _port = _httpServer.port;
    _httpServer.listen(_handleRequest, onError: _ignoreFailedConnection);
  }

  Future<bool> _isAnswering() async {
    final httpClient = HttpClient()
      ..connectionTimeout = _healthCheckConnectionTimeout;
    try {
      final request = await httpClient.getUrl(
        _readerAssetUri(ReaderAssets.styleSheetFileName),
      );
      final response = await request.close().timeout(
        _healthCheckResponseTimeout,
      );
      await response.drain<void>();
      return response.statusCode == HttpStatus.ok;
    } on Exception {
      return false;
    } finally {
      httpClient.close(force: true);
    }
  }

  Uri _readerAssetUri(String fileName) =>
      origin.replace(path: '/${ReaderAssets.urlPathSegment}/$fileName');

  Future<void> _handleRequest(HttpRequest request) async {
    final response = request.response;
    await _writeResponse(
      request.uri.pathSegments,
      response,
    ).onError<IOException>(_ignoreConnectionClosedByReader);
    await response.close().onError<IOException>(
      _ignoreConnectionClosedByReader,
    );
  }

  Future<void> _writeResponse(
    List<String> pathSegments,
    HttpResponse response,
  ) async {
    if (_isReaderAssetRequest(pathSegments)) {
      return _writeReaderAsset(pathSegments.last, response);
    }
    final Uint8List? fileBytes = await _bookFileAt(pathSegments);
    if (fileBytes == null) {
      response.statusCode = HttpStatus.notFound;
      return;
    }
    final String filePath = pathSegments.last;
    if (ContentTypes.isChapter(filePath)) {
      return _writeChapter(filePath, fileBytes, response);
    }
    response.headers.contentType = ContentTypes.forPath(filePath);
    response.add(fileBytes);
  }

  bool _isReaderAssetRequest(List<String> pathSegments) =>
      pathSegments.length == 2 &&
      pathSegments.first == ReaderAssets.urlPathSegment;

  void _writeReaderAsset(String fileName, HttpResponse response) {
    final assetContent = _readerAssets.contentOf(fileName);
    if (assetContent == null) {
      response.statusCode = HttpStatus.notFound;
      return;
    }
    response.headers.contentType = ContentTypes.forPath(fileName);
    response.write(assetContent);
  }

  Future<Uint8List?> _bookFileAt(List<String> pathSegments) async {
    if (pathSegments.length <= _bookIdSegmentCount) {
      return null;
    }
    return _bookContent.read(
      pathSegments.first,
      pathSegments.skip(_bookIdSegmentCount).join('/'),
    );
  }

  void _writeChapter(
    String filePath,
    Uint8List fileBytes,
    HttpResponse response,
  ) {
    final chapter = ChapterDocument(
      filePath: filePath,
      markup: utf8.decode(fileBytes, allowMalformed: true),
    );
    response.headers.contentType = chapter.contentType;
    response.write(
      chapter.withInjectedHeadMarkup(ReaderAssets.chapterHeadMarkup),
    );
  }

  static void _ignoreFailedConnection(Object error) {}

  static void _ignoreAlreadyClosedSocket(Object error, StackTrace stackTrace) {}

  static void _ignoreConnectionClosedByReader(
    Object error,
    StackTrace stackTrace,
  ) {}
}
