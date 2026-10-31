// The Desk's face to the page: its size, focus, and the scripted demos the chapter buttons run.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { reduced } = window.Isla;

  // Types `text` into the search field a letter at a time.
  function typeInto(desk, text) {
    const { state, runSearch } = desk;
    if (reduced()) {
      state.search.input.value = state.search.query = text;
      runSearch();
      return;
    }
    let i = 0;
    const s = state.search;
    const step = () => {
      if (state.search !== s || i >= text.length) return;
      s.input.value = s.query = text.slice(0, ++i);
      runSearch();
      setTimeout(step, 180);
    };
    setTimeout(step, 300);
  }

  FX.deskDemo = (desk) => {
    const { state, el, say, shelfEl, look } = desk;
    return {
      el,
      w: 1040,
      h: 680,
      radius: 28,
      focus: desk.refocus,
      // The demo buttons around the stage.
      browse() {
        desk.closeSheet(false);
        look.close(false);
        desk.closeSearch(false);
        desk.closeScan(false);
        desk.closeMenu(false);
        if (state.path !== '~/Documents/Apartment') desk.navigate('~/Documents/Apartment', { quiet: true });
        desk.refocus();
      },
      quickLook(name) {
        this.browse();
        const list = desk.entries();
        const i = Math.max(0, list.findIndex((e) => e.name === name));
        desk.openLook(i);
      },
      search(text, inside) {
        desk.closeSheet(false);
        look.close(false);
        desk.closeScan(false);
        say(inside ? `Searching for “${text}” in names and inside files, from this folder.` : `Searching for “${text}”.`);
        desk.openSearch('', true);
        state.search.inside = !!inside;
        desk.runSearch();
        typeInto(desk, text);
      },
      shelf() {
        this.browse();
        desk.toggleShelf(true);
        shelfEl.querySelector('.fd-shelf-move').focus({ preventScroll: true });
      },
      print(name) {
        this.browse();
        const list = desk.entries();
        const i = Math.max(0, list.findIndex((e) => e.name === name));
        desk.selectOnly(i);
        desk.openPrint([list[i]]);
      },
      scan() {
        desk.closeSheet(false);
        look.close(false);
        desk.openScan();
      },
      // Opens a folder (a screenshot's Folder, a recording's Show in Files).
      go(path) {
        this.browse();
        desk.navigate(path, { quiet: true });
      },
    };
  };
})();
