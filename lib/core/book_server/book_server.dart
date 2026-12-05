import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as path;

import 'package:lucerna/core/book_server/book_content_server.dart';
import 'package:lucerna/core/book_server/chapter_document.dart';
import 'package:lucerna/core/book_server/content_types.dart';
import 'package:lucerna/core/book_server/reader_assets.dart';

class BookServer implements BookContentServer {
  BookServer._(this._booksDirectory, this._readerAssets);

  static const _anyFreePort = 0;
  static const _healthCheckConnectionTimeout = Duration(seconds: 1);
  static const _healthCheckResponseTimeout = Duration(seconds: 2);

  final Directory _booksDirectory;
  final ReaderAssets _readerAssets;
  final _portChanges = StreamController<void>.broadcast();
  late HttpServer _httpServer;
  late int _port;
  late final AppLifecycleListener _appLifecycleListener;

  static Future<BookServer> start(
    Directory booksDirectory,
    ReaderAssets readerAssets,
  ) async {
    final bookServer = BookServer._(booksDirectory, readerAssets);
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
    final bookFile = await _bookFileAt(pathSegments);
    if (bookFile == null) {
      response.statusCode = HttpStatus.notFound;
      return;
    }
    if (ContentTypes.isChapter(bookFile.path)) {
      return _writeChapter(bookFile, response);
    }
    response.headers.contentType = ContentTypes.forPath(bookFile.path);
    await response.addStream(bookFile.openRead());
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

  Future<File?> _bookFileAt(List<String> pathSegments) async {
    final filePath = path.normalize(
      path.joinAll([_booksDirectory.path, ...pathSegments]),
    );
    final isInsideBooksDirectory = path.isWithin(
      _booksDirectory.path,
      filePath,
    );
    final file = File(filePath);
    return isInsideBooksDirectory && await file.exists() ? file : null;
  }

  Future<void> _writeChapter(File chapterFile, HttpResponse response) async {
    final chapter = ChapterDocument(
      filePath: chapterFile.path,
      markup: utf8.decode(
        await chapterFile.readAsBytes(),
        allowMalformed: true,
      ),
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
