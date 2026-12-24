import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';
import 'package:lucerna/formats/pdf/display/pdf_theme_filter.dart';
import 'package:lucerna/formats/pdf/interfaces/pdf_page_viewer.dart';
import 'package:lucerna/formats/pdf/logic/pdf_visible_area.dart';
import 'package:lucerna/formats/pdf/models/pdf_view_position.dart';

class PdfrxPageViewer implements PdfPageViewer {
  PdfrxPageViewer();

  static const positionSettleDelay = Duration(milliseconds: 300);
  static const _firstPageNumber = 1;
  static const _pageStart = 0.0;
  static const _pagedLayout = SequentialPagesLayout(
    scrollDirection: Axis.horizontal,
    fitMode: PdfFitMode.fit,
  );
  static const _scrolledLayout = SequentialPagesLayout(
    fitMode: PdfFitMode.fill,
  );
  static const _turnPage = PdfPaging();
  static final Set<LogicalKeyboardKey> _pageTurningKeys = {
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  };

  static bool? _leavePageTurningKeysToReader(
    PdfViewerKeyHandlerParams handlerParams,
    LogicalKeyboardKey pressedKey,
    bool isFirstPress,
  ) => _pageTurningKeys.contains(pressedKey) ? false : null;

  final PdfViewerController _controller = PdfViewerController();
  final StreamController<PdfViewPosition> _positionChanges =
      StreamController<PdfViewPosition>.broadcast();
  final StreamController<WheelScroll> _wheelScrolls =
      StreamController<WheelScroll>.broadcast();
  final ValueNotifier<_ViewerLook> _look = ValueNotifier(
    const _ViewerLook(
      theme: ReaderTheme.day,
      layout: ReaderSettings.defaultLayout,
    ),
  );
  late final Widget _view = ValueListenableBuilder<_ViewerLook>(
    valueListenable: _look,
    builder: (context, look, child) => Listener(
      onPointerSignal: _onPointerSignal,
      onPointerPanZoomUpdate: _onTrackpadMoved,
      child: _buildViewer(look),
    ),
  );
  Uint8List? _documentBytes;
  String _documentName = '';
  PdfViewPosition _startAt = const PdfViewPosition(
    pageIndex: 0,
    pageProgression: _pageStart,
    documentProgression: _pageStart,
  );
  PdfViewPosition? _lastPosition;
  double _zoom = ReaderSettings.defaultZoom;
  bool _isReady = false;
  Timer? _settleTimer;

  @override
  Stream<PdfViewPosition> get positionChanges => _positionChanges.stream;

  @override
  Stream<WheelScroll> get wheelScrolls => _wheelScrolls.stream;

  @override
  void show(
    Uint8List documentBytes, {
    required String documentName,
    required PdfViewPosition startAt,
  }) {
    _documentBytes = documentBytes;
    _documentName = documentName;
    _startAt = startAt;
  }

  @override
  Future<void> goToPage(int pageIndex) async {
    if (!_isReady) {
      return;
    }
    await _controller.goToPage(
      pageNumber: pageIndex + _firstPageNumber,
      anchor: PdfPageAnchor.top,
    );
  }

  @override
  void applyTheme(ReaderTheme theme) =>
      _look.value = _ViewerLook(theme: theme, layout: _look.value.layout);

  @override
  void applyLayout(ReaderLayout layout) {
    if (layout == _look.value.layout) {
      return;
    }
    _look.value = _ViewerLook(theme: _look.value.theme, layout: layout);
    final int? pageIndexBeforeChange = _lastPosition?.pageIndex;
    if (_isReady && pageIndexBeforeChange != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_returnToPage(pageIndexBeforeChange)),
      );
    }
  }

  @override
  Future<void> zoomTo(double zoom) async {
    _zoom = zoom;
    if (_isReady) {
      await _controller.setZoom(_controller.centerPosition, zoom);
    }
  }

  @override
  Widget buildView() => _view;

  @override
  Future<void> close() async {
    _settleTimer?.cancel();
    if (_isReady) {
      _controller.removeListener(_onViewChanged);
    }
    _isReady = false;
    await _positionChanges.close();
    await _wheelScrolls.close();
    _look.dispose();
  }

  void _onPointerSignal(PointerSignalEvent signal) {
    if (signal is PointerScrollEvent) {
      _reportWheelScroll(signal.scrollDelta);
    }
  }

  void _onTrackpadMoved(PointerPanZoomUpdateEvent movement) =>
      _reportWheelScroll(-movement.panDelta);

  void _reportWheelScroll(Offset scrollDelta) {
    final bool isUpOrDown = scrollDelta.dy.abs() > scrollDelta.dx.abs();
    if (isUpOrDown && _isWholePageVisible && !_wheelScrolls.isClosed) {
      _wheelScrolls.add(
        WheelScroll(
          scrollDelta.dy,
          movesPage: _look.value.layout == ReaderLayout.scrolled,
        ),
      );
    }
  }

  bool get _isWholePageVisible =>
      _isReady &&
      _controller.isReady &&
      PdfVisibleArea.showsWholePage(
        _controller.layout.pageLayouts,
        _controller.visibleRect,
      );

  Widget _buildViewer(_ViewerLook look) {
    final Uint8List? documentBytes = _documentBytes;
    if (documentBytes == null) {
      return const SizedBox.shrink();
    }
    final bool isPaged = look.layout == ReaderLayout.paged;
    return PdfViewer.data(
      documentBytes,
      sourceName: _documentName,
      controller: _controller,
      initialPageNumber: _startAt.pageIndex + _firstPageNumber,
      params: PdfViewerParams(
        backgroundColor: Color(look.theme.backgroundColorValue),
        pageImageColorFilter: PdfThemeFilter.of(look.theme),
        layoutStrategy: isPaged ? _pagedLayout : _scrolledLayout,
        paging: isPaged ? _turnPage : null,
        pageDropShadow: null,
        enableKeyboardNavigation: false,
        onKey: _leavePageTurningKeysToReader,
        textSelectionParams: const PdfTextSelectionParams(enabled: false),
        onViewerReady: _onViewerReady,
      ),
    );
  }

  Future<void> _onViewerReady(
    PdfDocument document,
    PdfViewerController controller,
  ) async {
    if (!_isReady) {
      controller.addListener(_onViewChanged);
    }
    _isReady = true;
    if (_zoom != ReaderSettings.defaultZoom) {
      await controller.setZoom(
        controller.centerPosition,
        _zoom,
        duration: Duration.zero,
      );
    }
    await _returnWithinStartPage();
    _reportPosition();
  }

  Future<void> _returnWithinStartPage() async {
    final List<Rect> pageRects = _controller.layout.pageLayouts;
    if (_startAt.pageIndex >= pageRects.length) {
      return;
    }
    final Rect pageRect = pageRects[_startAt.pageIndex];
    final Rect visibleRect = _controller.visibleRect;
    if (pageRect.height <= visibleRect.height) {
      return;
    }
    await _controller.goToPosition(
      documentOffset: Offset(
        visibleRect.left,
        PdfVisibleArea.viewTopFor(
          pageRect,
          visibleRect.height,
          _startAt.pageProgression,
        ),
      ),
    );
  }

  Future<void> _returnToPage(int pageIndex) async {
    if (_isReady) {
      await _controller.goToPage(
        pageNumber: pageIndex + _firstPageNumber,
        anchor: PdfPageAnchor.top,
        duration: Duration.zero,
      );
    }
  }

  void _onViewChanged() {
    _settleTimer?.cancel();
    _settleTimer = Timer(positionSettleDelay, _reportPosition);
  }

  void _reportPosition() {
    if (!_isReady || !_controller.isReady || _positionChanges.isClosed) {
      return;
    }
    final PdfViewPosition? position = PdfVisibleArea.positionOf(
      _controller.layout.pageLayouts,
      _controller.visibleRect,
    );
    if (position == null || position == _lastPosition) {
      return;
    }
    _lastPosition = position;
    _positionChanges.add(position);
  }
}

class _ViewerLook {
  const _ViewerLook({required this.theme, required this.layout});

  final ReaderTheme theme;
  final ReaderLayout layout;
}
