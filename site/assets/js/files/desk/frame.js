// The Desk's state and its window skeleton: places, toolbar, listing, jobs, status and shelf.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h, rv } = window.Isla;
  const { Store, button, nextId } = FX;

  function makeState(d) {
    const state = {
      path: d.start || '~/Documents/Apartment',
      back: [],
      fwd: [],
      view: 'list',
      sel: new Set(),
      cursor: 0,
      anchor: 0,
      shelf: [],
      shelfOpen: false,
      search: null,
      scanning: false,
      editingPath: false,
      ejected: false,
      jobs: [],
      sheet: null,
    };
    // Already on the shelf: files collected earlier from other folders.
    ['~/Downloads/deposit_receipt.pdf', '~/Documents/Work/reference_letter.pdf', '~/Desktop/inventory_checklist.ods'].forEach((p) => {
      const n = Store.get(p);
      if (n) state.shelf.push(n);
    });
    return state;
  }

  function buildToolbar(desk) {
    const { state } = desk;
    const backBtn = button('fd-icon', glyph('back'), 'Back', () => desk.goBack());
    const fwdBtn = button('fd-icon', glyph('forward'), 'Forward', () => desk.goForward());
    const crumbs = h('div', 'fd-crumbs');
    const pathInput = h('input', 'fd-pathinput');
    pathInput.type = 'text';
    pathInput.spellcheck = false;
    pathInput.autocomplete = 'off';
    pathInput.setAttribute('aria-label', 'Type a path');
    const pathBar = h('div', 'fd-path', [crumbs, pathInput]);
    pathBar.addEventListener('dblclick', (e) => {
      if (e.target === pathBar || e.target === crumbs) desk.editPath();
    });
    const searchLabel = h('span');
    const searchBtn = button('fd-searchbtn', [glyph('magnify'), searchLabel], 'Search', () => (state.search ? desk.closeSearch(true) : desk.openSearch('', true)));
    const listBtn = button('fd-seg', glyph('list'), 'List', () => desk.setView('list'));
    const gridBtn = button('fd-seg', glyph('grid'), 'Grid', () => desk.setView('grid'));
    const shelfBadge = h('span', 'fd-badge');
    const shelfBtn = button('fd-icon', [glyph('tray_full'), shelfBadge], 'Shelf (Ctrl+Shift+S)', () => desk.toggleShelf());
    const emptyTrashBtn = button('fd-pillbtn is-danger', 'Empty Trash', null, () => desk.confirmEmptyTrash());
    const toolbar = h('div', 'fd-toolbar', [
      h('div', 'fd-history', [backBtn, fwdBtn]),
      pathBar,
      h('div', 'fd-tools', [searchBtn, h('div', 'fd-segs', [listBtn, gridBtn]), emptyTrashBtn, shelfBtn]),
    ]);
    Object.assign(desk, { backBtn, fwdBtn, crumbs, pathInput, pathBar, searchLabel, searchBtn, listBtn, gridBtn, shelfBadge, shelfBtn, emptyTrashBtn });
    return toolbar;
  }

  function buildContent(desk) {
    const listbox = h('div', 'fd-items');
    listbox.tabIndex = 0;
    listbox.setAttribute('role', 'listbox');
    listbox.setAttribute('aria-multiselectable', 'true');
    listbox.id = nextId('fd-items');
    const header = h('div', 'fd-header', [
      h('span', null, 'Name'),
      h('span', 'fd-col-size', 'Size'),
      h('span', 'fd-col-when', 'Modified'),
    ]);
    const empty = h('div', 'fd-empty');
    const browse = h('div', 'fd-browse', [header, listbox, empty]);
    const searchHost = h('div', 'fd-searchhost');
    const scanHost = h('div', 'fd-scanhost');
    const content = h('div', 'fd-content', [browse, searchHost, scanHost]);
    Object.assign(desk, { listbox, header, empty, browse, searchHost, scanHost });
    return content;
  }

  /* overlays: menu and sheets (Quick Look comes with the listing) */
  function buildOverlays(desk) {
    const menuLayer = h('div', 'fd-menulayer');
    menuLayer.addEventListener('pointerdown', (e) => {
      if (e.target === menuLayer) desk.closeMenu(false);
    });
    menuLayer.addEventListener('contextmenu', (e) => {
      if (e.target === menuLayer) {
        e.preventDefault();
        desk.closeMenu(false);
      }
    });
    const sheetLayer = h('div', 'fd-sheetlayer');
    desk.el.append(menuLayer, sheetLayer);
    Object.assign(desk, { menuLayer, sheetLayer });
  }

  // FilesView.qml: 1040 by 680, radius 28. Places on the left, a toolbar
  // with history, path bar, view and shelf over the list or grid, jobs and
  // a status line at the bottom.
  FX.deskFrame = (d) => {
    const desk = { d, say: (text) => d.onStatus && d.onStatus(text), state: makeState(d) };
    const el = h('div', 'i-view-inner i-files');
    const frame = rv(h('div', 'fd-frame'), 60, '0.97');
    el.append(frame);
    desk.el = el;

    /* sidebar */
    const sidebar = h('nav', 'fd-side');
    sidebar.setAttribute('aria-label', 'Places');
    const usage = h('div', 'fd-usage');

    const toolbar = buildToolbar(desk);
    const content = buildContent(desk);
    const jobsEl = h('div', 'fd-jobs');
    const countEl = h('span', 'fd-count');
    const hintsEl = h('span', 'fd-hints');
    const statusEl = h('div', 'fd-status', [countEl, hintsEl]);
    const main = h('div', 'fd-main', [toolbar, content, jobsEl, statusEl]);

    /* shelf */
    const shelfEl = h('aside', 'fd-shelf');
    shelfEl.setAttribute('aria-label', 'Shelf');
    frame.append(sidebar, main, shelfEl);
    Object.assign(desk, { sidebar, usage, jobsEl, countEl, hintsEl, shelfEl });

    buildOverlays(desk);
    return desk;
  };
})();
