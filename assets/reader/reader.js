(() => {
  const scrollingRoot = document.scrollingElement || document.documentElement;
  const scrollOverlapFraction = 0.1;
  const scrollReportDelayMilliseconds = 250;

  const sendToApp = (message) =>
    window.ReaderBridge?.postMessage(JSON.stringify(message));

  const clamp = (value, lowest, highest) =>
    Math.min(Math.max(value, lowest), highest);

  let chapterProgression = 0;

  const reportPosition = (progression, page, pages) => {
    chapterProgression = progression;
    sendToApp({ type: 'position', progression, page, pages });
  };

  const pagedLayout = {
    exactViewportWidth: () =>
      document.documentElement.getBoundingClientRect().width,
    pageCount() {
      return Math.max(1, Math.round(scrollingRoot.scrollWidth / this.exactViewportWidth()));
    },
    currentPageIndex() {
      return Math.round(scrollingRoot.scrollLeft / this.exactViewportWidth());
    },
    showPage(pageIndex) {
      const lastPageIndex = this.pageCount() - 1;
      const targetPageIndex = clamp(pageIndex, 0, lastPageIndex);
      scrollingRoot.scrollTop = 0;
      scrollingRoot.scrollLeft = targetPageIndex * this.exactViewportWidth();
      reportPosition(
        lastPageIndex > 0 ? targetPageIndex / lastPageIndex : 0,
        targetPageIndex + 1,
        lastPageIndex + 1,
      );
    },
    goToProgression(progression) {
      this.showPage(Math.round(progression * (this.pageCount() - 1)));
    },
    next() {
      const isOnLastPage = this.currentPageIndex() >= this.pageCount() - 1;
      isOnLastPage ? sendToApp({ type: 'end' }) : this.showPage(this.currentPageIndex() + 1);
    },
    prev() {
      const isOnFirstPage = this.currentPageIndex() <= 0;
      isOnFirstPage ? sendToApp({ type: 'start' }) : this.showPage(this.currentPageIndex() - 1);
    },
    onScroll() {
      if (scrollingRoot.scrollTop !== 0) scrollingRoot.scrollTop = 0;
    },
    onResize() {
      this.goToProgression(chapterProgression);
    },
  };

  const scrolledLayout = {
    scrollableHeight: () =>
      Math.max(0, scrollingRoot.scrollHeight - window.innerHeight),
    progression() {
      const scrollableHeight = this.scrollableHeight();
      return scrollableHeight > 0 ? clamp(scrollingRoot.scrollTop / scrollableHeight, 0, 1) : 0;
    },
    isAtEnd() {
      return scrollingRoot.scrollTop >= this.scrollableHeight() - 1;
    },
    isAtStart: () => scrollingRoot.scrollTop <= 0,
    scrollStep: () => window.innerHeight * (1 - scrollOverlapFraction),
    report() {
      const screenCount = Math.max(1, Math.ceil(scrollingRoot.scrollHeight / window.innerHeight));
      const screenNumber = this.isAtEnd()
        ? screenCount
        : Math.min(screenCount, Math.floor(scrollingRoot.scrollTop / window.innerHeight) + 1);
      reportPosition(this.progression(), screenNumber, screenCount);
    },
    goToProgression(progression) {
      scrollingRoot.scrollLeft = 0;
      scrollingRoot.scrollTop = progression * this.scrollableHeight();
      this.report();
    },
    next() {
      this.isAtEnd() ? sendToApp({ type: 'end' }) : scrollingRoot.scrollBy({ top: this.scrollStep(), behavior: 'smooth' });
    },
    prev() {
      this.isAtStart() ? sendToApp({ type: 'start' }) : scrollingRoot.scrollBy({ top: -this.scrollStep(), behavior: 'smooth' });
    },
    onScroll() {
      this.report();
    },
    onResize() {},
  };

  let layout = pagedLayout;
  let pendingScrollReport;

  function applyStyle(settings) {
    const root = document.documentElement;
    root.style.setProperty('--reader-background', settings.background);
    root.style.setProperty('--reader-text', settings.text);
    root.style.setProperty('--font-scale', String(settings.fontScale));
    root.style.setProperty('--reader-line-height', String(settings.lineHeight));
    if (settings.fontFamily) {
      root.style.setProperty('--reader-font', settings.fontFamily);
      root.dataset.font = settings.fontFamily;
    } else {
      delete root.dataset.font;
    }
    root.dataset.layout = settings.layout;
    layout = settings.layout === 'scrolled' ? scrolledLayout : pagedLayout;
  }

  window.reader = {
    init(settings) {
      applyStyle(settings);
      layout.goToProgression(settings.progression);
    },
    applySettings(settings) {
      const progressionBeforeRestyle = chapterProgression;
      applyStyle(settings);
      layout.goToProgression(progressionBeforeRestyle);
    },
    next: () => layout.next(),
    prev: () => layout.prev(),
  };

  window.addEventListener('scroll', () => {
    clearTimeout(pendingScrollReport);
    pendingScrollReport = setTimeout(() => layout.onScroll(), scrollReportDelayMilliseconds);
  });
  window.addEventListener('resize', () => layout.onResize());
  window.addEventListener('load', () => sendToApp({ type: 'ready' }));
})();
