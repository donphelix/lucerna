(() => {
  const scrollingRoot = document.scrollingElement || document.documentElement;

  const sendToApp = (message) =>
    window.ReaderBridge?.postMessage(JSON.stringify(message));

  const exactViewportWidth = () =>
    document.documentElement.getBoundingClientRect().width;

  const pageCount = () =>
    Math.max(1, Math.round(scrollingRoot.scrollWidth / exactViewportWidth()));

  const currentPageIndex = () =>
    Math.round(scrollingRoot.scrollLeft / exactViewportWidth());

  let chapterProgression = 0;

  function showPage(pageIndex) {
    const lastPageIndex = pageCount() - 1;
    const targetPageIndex = Math.min(Math.max(pageIndex, 0), lastPageIndex);
    scrollingRoot.scrollLeft = targetPageIndex * exactViewportWidth();
    chapterProgression = lastPageIndex > 0 ? targetPageIndex / lastPageIndex : 0;
    sendToApp({ type: 'position', progression: chapterProgression });
  }

  const goToProgression = (progression) =>
    showPage(Math.round(progression * (pageCount() - 1)));

  function applyStyle(settings) {
    const rootStyle = document.documentElement.style;
    rootStyle.setProperty('--reader-background', settings.background);
    rootStyle.setProperty('--reader-text', settings.text);
    rootStyle.setProperty('--font-scale', String(settings.fontScale));
  }

  window.reader = {
    init(settings) {
      applyStyle(settings);
      goToProgression(settings.progression);
    },
    applySettings(settings) {
      const progressionBeforeRestyle = chapterProgression;
      applyStyle(settings);
      goToProgression(progressionBeforeRestyle);
    },
    next() {
      const isOnLastPage = currentPageIndex() >= pageCount() - 1;
      isOnLastPage ? sendToApp({ type: 'end' }) : showPage(currentPageIndex() + 1);
    },
    prev() {
      const isOnFirstPage = currentPageIndex() <= 0;
      isOnFirstPage ? sendToApp({ type: 'start' }) : showPage(currentPageIndex() - 1);
    },
  };

  window.addEventListener('resize', () => goToProgression(chapterProgression));
  window.addEventListener('load', () => sendToApp({ type: 'ready' }));
})();
