import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'package:lucerna/core/book_server/book_content_server.dart';
import 'package:lucerna/core/books/interfaces/book_content_store.dart';
import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/epub/display/reader_page_style.dart';
import 'package:lucerna/formats/epub/display/reader_script_message.dart';
import 'package:lucerna/formats/epub/parsing/epub_content.dart';
import 'package:lucerna/formats/epub/parsing/epub_manifest.dart';
import 'package:lucerna/formats/interfaces/base_reader_adapter.dart';
import 'package:lucerna/formats/interfaces/has_page_numbers.dart';
import 'package:lucerna/formats/interfaces/has_table_of_contents.dart';
import 'package:lucerna/formats/interfaces/reports_page_clicks.dart';
import 'package:lucerna/formats/interfaces/reports_wheel_scrolls.dart';
import 'package:lucerna/formats/interfaces/restylable.dart';
import 'package:lucerna/formats/interfaces/themable.dart';
import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/chapter_words.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';

class EpubAdapter extends BaseReaderAdapter
    implements
        HasTableOfContents,
        HasPageNumbers,
        Themable,
        Restylable,
        ReportsPageClicks,
        ReportsWheelScrolls {
  EpubAdapter(this._store, this._contentServer);

  static const _bridgeChannelName = 'ReaderBridge';
  static const _firstChapterIndex = 0;
  static const _chapterStart = 0.0;
  static const _chapterEnd = 1.0;

  final BookContentStore _store;
  final BookContentServer _contentServer;

  late final WebViewController _webView;
  late final String _bookId;
  late final EpubManifest _manifest;
  final _chapterPageChanges = StreamController<ChapterPage>.broadcast();
  final _clicksAcrossPage = StreamController<double>.broadcast();
  final _wheelScrolls = StreamController<WheelScroll>.broadcast();
  StreamSubscription<void>? _portChangesSubscription;
  ReaderSettings _settings = const ReaderSettings();
  ReaderTheme _theme = ReaderTheme.day;
  int _chapterIndex = _firstChapterIndex;
  double _chapterProgression = _chapterStart;
  ChapterWords? _chapterWords;
  bool _isChapterScriptReady = false;
  late final Widget _view = _createView();

  @override
  List<TableOfContentsEntry> get tableOfContents => _manifest.tableOfContents;

  @override
  Stream<ChapterPage> get chapterPageChanges => _chapterPageChanges.stream;

  @override
  Stream<double> get clicksAcrossPage => _clicksAcrossPage.stream;

  @override
  Stream<WheelScroll> get wheelScrolls => _wheelScrolls.stream;

  @override
  Future<void> onOpen(Book book, Locator? startAt) async {
    _bookId = book.id;
    _manifest = await EpubManifest.load(BookFiles(_store, book.id));
    _webView = WebViewController();
    await _webView.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _colorWebViewBackground();
    await _webView.addJavaScriptChannel(
      _bridgeChannelName,
      onMessageReceived: _handleScriptMessage,
    );
    await _webView.setNavigationDelegate(
      NavigationDelegate(onNavigationRequest: _keepNavigationInsideBook),
    );
    _portChangesSubscription = _contentServer.portChanges.listen(
      (_) => unawaited(_loadChapter(_chapterIndex, _chapterProgression)),
    );
    await _loadChapter(
      startAt?.chapterIndex ?? _firstChapterIndex,
      startAt?.chapterProgression ?? _chapterStart,
    );
  }

  @override
  Future<void> onNextPage() => _runChapterScript('reader.next()');

  @override
  Future<void> onPreviousPage() => _runChapterScript('reader.prev()');

  @override
  Future<void> goToChapter(int chapterIndex) =>
      whenOpen(() => _loadChapter(chapterIndex, _chapterStart));

  @override
  Future<void> applyTheme(ReaderTheme theme) {
    _theme = theme;
    return whenOpen(() async {
      await _colorWebViewBackground();
      await _applyPageStyle();
    });
  }

  @override
  Future<void> applySettings(ReaderSettings settings) {
    final bool isLayoutChanging = settings.layout != _settings.layout;
    _settings = settings;
    return whenOpen(() async {
      if (isLayoutChanging) {
        return _loadChapter(_chapterIndex, _chapterProgression);
      }
      await _applyPageStyle();
    });
  }

  Future<void> _applyPageStyle() => _runChapterScript(
    'reader.applySettings(${jsonEncode(ReaderPageStyle(_settings, _theme).toJson())})',
  );

  @override
  Widget buildView() => _view;

  Widget _createView() {
    final gestureRecognizers = {
      Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
    };
    if (_webView.platform case final AndroidWebViewController androidWebView) {
      return WebViewWidget.fromPlatformCreationParams(
        params: AndroidWebViewWidgetCreationParams(
          controller: androidWebView,
          gestureRecognizers: gestureRecognizers,
          displayWithHybridComposition: true,
        ),
      );
    }
    return WebViewWidget(
      controller: _webView,
      gestureRecognizers: gestureRecognizers,
    );
  }

  @override
  Future<void> onClose() async {
    await _portChangesSubscription?.cancel();
    await _chapterPageChanges.close();
    await _clicksAcrossPage.close();
    await _wheelScrolls.close();
  }

  Future<void> _colorWebViewBackground() async {
    if (_canColorWebViewBackground) {
      await _webView.setBackgroundColor(_backgroundColor);
    }
  }

  static bool get _canColorWebViewBackground => !_isOnMac;

  static bool get _doesWebViewKeepMouseInput => _isOnMac;

  static bool get _isOnMac => defaultTargetPlatform == TargetPlatform.macOS;

  Color get _backgroundColor => Color(_theme.backgroundColorValue);

  bool get _hasNextChapter => _chapterIndex < _manifest.lastChapterIndex;

  bool get _hasPreviousChapter => _chapterIndex > _firstChapterIndex;

  Future<void> _loadChapter(int chapterIndex, double chapterProgression) {
    _chapterIndex = chapterIndex.clamp(
      _firstChapterIndex,
      _manifest.lastChapterIndex,
    );
    _chapterProgression = chapterProgression;
    _chapterWords = null;
    _isChapterScriptReady = false;
    final contentRoot = _contentServer
        .bookUri(_bookId)
        .resolve('${EpubContent.folderName}/');
    return _webView.loadRequest(
      contentRoot.resolve(_manifest.chapterPaths[_chapterIndex]),
    );
  }

  void _handleScriptMessage(JavaScriptMessage message) {
    switch (ReaderScriptMessage.parse(message.message)) {
      case ChapterReady():
        _isChapterScriptReady = true;
        unawaited(_initializeChapterScript());
      case PositionReported(
        :final chapterProgression,
        :final chapterPage,
        :final chapterWords,
      ):
        _chapterProgression = chapterProgression;
        _chapterWords = chapterWords;
        reportPosition(_currentLocator());
        if (chapterPage != null && !_chapterPageChanges.isClosed) {
          _chapterPageChanges.add(chapterPage);
        }
      case ReachedChapterEnd() when _hasNextChapter:
        unawaited(_loadChapter(_chapterIndex + 1, _chapterStart));
      case ReachedChapterStart() when _hasPreviousChapter:
        unawaited(_loadChapter(_chapterIndex - 1, _chapterEnd));
      case PageClicked(:final fractionAcross)
          when _doesWebViewKeepMouseInput && !_clicksAcrossPage.isClosed:
        _clicksAcrossPage.add(fractionAcross);
      case WheelScrolled(:final wheelScroll)
          when _doesWebViewKeepMouseInput && !_wheelScrolls.isClosed:
        _wheelScrolls.add(wheelScroll);
      case PageClicked() ||
          WheelScrolled() ||
          ReachedChapterEnd() ||
          ReachedChapterStart() ||
          UnrecognizedMessage():
        break;
    }
  }

  Future<void> _initializeChapterScript() {
    final initialState = {
      ...ReaderPageStyle(_settings, _theme).toJson(),
      'progression': _chapterProgression,
    };
    return _runChapterScript('reader.init(${jsonEncode(initialState)})');
  }

  Locator _currentLocator() => Locator(
    bookId: _bookId,
    chapterIndex: _chapterIndex,
    chapterProgression: _chapterProgression,
    chapterWords: _chapterWords,
    bookProgression: _manifest.bookProgressionAt(
      _chapterIndex,
      _chapterProgression,
    ),
  );

  NavigationDecision _keepNavigationInsideBook(NavigationRequest request) {
    final isInsideBook =
        Uri.tryParse(request.url)?.origin == _contentServer.origin.origin;
    return isInsideBook
        ? NavigationDecision.navigate
        : NavigationDecision.prevent;
  }

  Future<void> _runChapterScript(String script) async {
    if (_isChapterScriptReady) {
      await _webView.runJavaScript(script);
    }
  }
}
