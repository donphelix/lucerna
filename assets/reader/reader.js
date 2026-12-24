(() => {
  const scrollingRoot = document.scrollingElement || document.documentElement;
  const scrollOverlapFraction = 0.1;
  const scrollReportDelayMilliseconds = 250;
  const wheelLineHeight = 40;
  const wheelPauseMilliseconds = 150;
  const strongerPushFactor = 1.5;
  const smallestNewPush = 8;

  const sendToApp = (message) =>
    window.ReaderBridge?.postMessage(JSON.stringify(message));

  const clamp = (value, lowest, highest) =>
    Math.min(Math.max(value, lowest), highest);

  let chapterProgression = 0;
  let progressionAwaitingViewport = null;
  let lastViewportSize = '';

  const hasViewport = () => window.innerWidth > 0 && window.innerHeight > 0;

  const viewportSize = () => `${window.innerWidth}x${window.innerHeight}`;

  const wordPattern = /\S+/g;

  const countWords = (text) => (text.match(wordPattern) || []).length;

  const isReadableTextNode = (node) =>
    !['SCRIPT', 'STYLE'].includes(node.parentElement?.tagName) && /\S/.test(node.textContent);

  const readableTextNodes = () => {
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, {
      acceptNode: (node) => (isReadableTextNode(node) ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_REJECT),
    });
    const textNodes = [];
    while (walker.nextNode()) textNodes.push(walker.currentNode);
    return textNodes;
  };

  const visibleLineBoxes = (textRange) =>
    Array.from(textRange.getClientRects()).filter((box) => box.width > 0 && box.height > 0);

  const measureWords = () => {
    const textRange = document.createRange();
    let wordCount = 0;
    let wordsBeforeShownPosition = 0;
    for (const textNode of readableTextNodes()) {
      textRange.selectNodeContents(textNode);
      const lineBoxes = visibleLineBoxes(textRange);
      if (lineBoxes.length === 0) continue;
      const wordsInNode = countWords(textNode.textContent);
      const totalLineWidth = lineBoxes.reduce((widthSoFar, box) => widthSoFar + box.width, 0);
      wordCount += wordsInNode;
      for (const box of lineBoxes) {
        if (layout.isBeforeShownPosition(box)) {
          wordsBeforeShownPosition += (wordsInNode * box.width) / totalLineWidth;
        }
      }
    }
    return { wordIndex: Math.round(wordsBeforeShownPosition), wordCount };
  };

  const reportPosition = (progression, page, pages) => {
    chapterProgression = progression;
    sendToApp({ type: 'position', progression, page, pages, ...measureWords() });
  };

  const pagedLayout = {
    shownPageIndex: 0,
    exactViewportWidth: () =>
      document.documentElement.getBoundingClientRect().width,
    pageCount() {
      return Math.max(1, Math.round(document.body.scrollWidth / this.exactViewportWidth()));
    },
    showPage(pageIndex) {
      const lastPageIndex = this.pageCount() - 1;
      this.shownPageIndex = clamp(pageIndex, 0, lastPageIndex);
      scrollingRoot.scrollTop = 0;
      scrollingRoot.scrollLeft = 0;
      const pageOffset = this.shownPageIndex * this.exactViewportWidth();
      document.body.style.transform = `translateX(${-pageOffset}px)`;
      reportPosition(
        lastPageIndex > 0 ? this.shownPageIndex / lastPageIndex : 0,
        this.shownPageIndex + 1,
        lastPageIndex + 1,
      );
    },
    goToProgression(progression) {
      this.showPage(Math.round(progression * (this.pageCount() - 1)));
    },
    next() {
      const isOnLastPage = this.shownPageIndex >= this.pageCount() - 1;
      isOnLastPage ? sendToApp({ type: 'end' }) : this.showPage(this.shownPageIndex + 1);
    },
    prev() {
      const isOnFirstPage = this.shownPageIndex <= 0;
      isOnFirstPage ? sendToApp({ type: 'start' }) : this.showPage(this.shownPageIndex - 1);
    },
    isBeforeShownPosition: (box) => box.left + box.width / 2 < 0,
    canScroll: () => false,
    onScroll() {
      if (scrollingRoot.scrollTop !== 0) scrollingRoot.scrollTop = 0;
      if (scrollingRoot.scrollLeft !== 0) scrollingRoot.scrollLeft = 0;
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
    canScroll(distance) {
      return distance > 0 ? !this.isAtEnd() : !this.isAtStart();
    },
    isBeforeShownPosition: (box) => box.top + box.height / 2 < 0,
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
    if (layout === scrolledLayout) document.body.style.transform = '';
  }

  function goToProgression(progression) {
    if (!hasViewport()) {
      progressionAwaitingViewport = progression;
      return;
    }
    progressionAwaitingViewport = null;
    lastViewportSize = viewportSize();
    layout.goToProgression(progression);
  }

  const progressionToKeep = () => progressionAwaitingViewport ?? chapterProgression;

  const isRestoringPosition = () => progressionAwaitingViewport !== null;

  const keepPositionWhenViewportChanges = () => {
    if (viewportSize() !== lastViewportSize) goToProgression(progressionToKeep());
  };

  window.reader = {
    init(settings) {
      applyStyle(settings);
      goToProgression(settings.progression);
    },
    applySettings(settings) {
      const progressionBeforeRestyle = progressionToKeep();
      applyStyle(settings);
      goToProgression(progressionBeforeRestyle);
    },
    next() {
      if (!isRestoringPosition()) layout.next();
    },
    prev() {
      if (!isRestoringPosition()) layout.prev();
    },
  };

  window.addEventListener('scroll', () => {
    clearTimeout(pendingScrollReport);
    pendingScrollReport = setTimeout(() => {
      if (!isRestoringPosition() && hasViewport()) layout.onScroll();
    }, scrollReportDelayMilliseconds);
  });
  const isSelectingText = () => !(window.getSelection()?.isCollapsed ?? true);

  const linkUnder = (click) => click.target.closest?.('a[href]');

  window.addEventListener('click', (click) => {
    if (linkUnder(click)) {
      if (layout === scrolledLayout) return;
      click.preventDefault();
    }
    if (isSelectingText() || !hasViewport()) return;
    sendToApp({ type: 'click', across: clamp(click.clientX / window.innerWidth, 0, 1) });
  });

  let isCoastingFromLastChapter = true;
  let lastWheelDistance = 0;
  let lastWheelAt = performance.now();

  const isNewPush = (distance) => {
    if (lastWheelDistance === 0 || Math.abs(distance) < smallestNewPush) return false;
    const isReversed = Math.sign(distance) !== Math.sign(lastWheelDistance);
    return isReversed || Math.abs(distance) > Math.abs(lastWheelDistance) * strongerPushFactor;
  };

  const isLeftOverFromLastChapter = (distance) => {
    const scrolledAt = performance.now();
    const hasPaused = scrolledAt - lastWheelAt >= wheelPauseMilliseconds;
    if (hasPaused || isNewPush(distance)) isCoastingFromLastChapter = false;
    lastWheelAt = scrolledAt;
    lastWheelDistance = distance;
    return isCoastingFromLastChapter;
  };

  window.addEventListener('wheel', (wheel) => {
    if (wheel.ctrlKey) return;
    const isSideways = Math.abs(wheel.deltaX) > Math.abs(wheel.deltaY);
    const distance = isSideways ? wheel.deltaX : wheel.deltaY;
    const isMeasuredInPixels = wheel.deltaMode === WheelEvent.DOM_DELTA_PIXEL;
    const forward = isMeasuredInPixels ? distance : distance * wheelLineHeight;
    if (isLeftOverFromLastChapter(forward)) {
      wheel.preventDefault();
      return;
    }
    sendToApp({ type: 'wheel', forward, movesPage: layout.canScroll(forward) });
  }, { passive: false });
  new ResizeObserver(keepPositionWhenViewportChanges).observe(document.documentElement);
  window.addEventListener('resize', keepPositionWhenViewportChanges);
  window.addEventListener('load', () => sendToApp({ type: 'ready' }));
})();
