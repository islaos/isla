// The Desk's drawing: places, toolbar and breadcrumbs, the list or grid, selection, hints and view.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h } = window.Isla;
  const { K, Store, button, ensureVisible, fmtSize, keycaps, localPoint, nameOfPath, parentLabel, thumb } = FX;

  const PLACES = [
    { path: '~', label: 'Home', g: 'home' },
    { path: 'recent:', label: 'Recent', g: 'recent' },
    { group: 'Folders' },
    { path: '~/Desktop', label: 'Desktop', g: 'desktop' },
    { path: '~/Documents', label: 'Documents', g: 'document' },
    { path: '~/Downloads', label: 'Downloads', g: 'downloads' },
    { path: '~/Pictures', label: 'Pictures', g: 'pictures' },
    { path: '~/Pictures/Screenshots', label: 'Screenshots', g: 'screenshots' },
    { path: '~/Videos', label: 'Videos', g: 'videos' },
    { path: '~/Music', label: 'Music', g: 'music' },
    { group: 'Drives' },
    { path: '/media/usb', label: 'USB drive', g: 'usb', eject: true },
    { path: '/media/backup', label: 'Backup disk', g: 'drive' },
    { path: 'trash:', label: 'Trash', g: 'trash' },
    { group: 'Network' },
    { path: 'scan:', label: 'Office scanner', g: 'scanner' },
  ];

  FX.deskRender = (desk) => {
    const { state, el, say, listbox, header, empty, browse, sidebar, usage, crumbs, pathBar, countEl, hintsEl } = desk;

    function placeRow(p) {
      const current = state.scanning ? p.path === 'scan:' : p.path === state.path;
      const count = p.path === 'trash:' && Store.trash.length ? h('span', 'fd-side-count', String(Store.trash.length)) : null;
      const row = button('fd-place' + (current ? ' is-current' : ''), [glyph(p.g, 'fd-place-g'), h('span', 'fd-place-name', p.label), count], null, () => {
        desk.navigate(p.path);
        desk.refocus();
      });
      if (current) row.setAttribute('aria-current', 'true');
      const wrap = h('div', 'fd-place-row', row);
      if (p.eject)
        wrap.append(
          button('fd-eject', glyph('eject'), 'Eject USB drive', () => {
            state.ejected = true;
            if (state.path.startsWith('/media/usb')) desk.navigate('~', { quiet: true });
            renderSidebar();
            say('USB drive ejected. It is safe to remove.');
            desk.refocus();
          })
        );
      return wrap;
    }
    function renderSidebar() {
      const nodes = [];
      let host = null;
      PLACES.forEach((p) => {
        if (p.group) {
          host = h('div', 'fd-side-group', h('span', 'fd-side-label', p.group));
          nodes.push(host);
          return;
        }
        if (p.eject && state.ejected) return;
        const wrap = placeRow(p);
        if (host) host.append(wrap);
        else nodes.push(wrap);
      });
      sidebar.replaceChildren(...nodes, usage);
      const drive = state.path.startsWith('/media/') ? Store.get(state.path.split('/').slice(0, 3).join('/')) : null;
      const [used, total] = drive && drive.usage ? [drive.usage[1] - drive.usage[0], drive.usage[1]] : [300, 512];
      const bar = h('span', 'fd-usage-bar', h('span'));
      bar.firstChild.style.width = (used / total) * 100 + '%';
      usage.replaceChildren(h('span', null, `${total - used} GB free of ${total} GB`), bar);
    }

    function renderButtons() {
      desk.backBtn.disabled = !state.back.length;
      desk.fwdBtn.disabled = !state.fwd.length;
      const name = state.path === '~' || desk.isVirtual() ? 'Home' : nameOfPath(state.path);
      desk.searchLabel.textContent = 'Search in ' + name;
      desk.searchBtn.setAttribute('aria-pressed', state.search ? 'true' : 'false');
      desk.listBtn.setAttribute('aria-pressed', state.view === 'list' ? 'true' : 'false');
      desk.gridBtn.setAttribute('aria-pressed', state.view === 'grid' ? 'true' : 'false');
      desk.shelfBtn.setAttribute('aria-pressed', state.shelfOpen ? 'true' : 'false');
      desk.shelfBadge.textContent = state.shelf.length ? String(state.shelf.length) : '';
      desk.shelfBadge.hidden = !state.shelf.length;
      desk.emptyTrashBtn.hidden = state.path !== 'trash:';
      desk.emptyTrashBtn.disabled = !Store.trash.length;
    }
    function renderToolbar() {
      renderButtons();
      // Breadcrumbs from Home (or the drive) down to here.
      pathBar.classList.toggle('is-editing', state.editingPath);
      if (state.editingPath) return;
      const parts = [];
      if (state.scanning) parts.push(['scan:', 'Office scanner']);
      else if (desk.isVirtual()) parts.push([state.path, nameOfPath(state.path)]);
      else {
        let node = Store.get(state.path);
        while (node) {
          parts.unshift([node.path, node.parent ? node.name : node.path === '~' ? 'Home' : node.name]);
          node = node.parent;
        }
      }
      crumbs.replaceChildren(
        ...parts.flatMap(([path, label], i) => {
          const last = i === parts.length - 1;
          const b = button('fd-crumb' + (last ? ' is-last' : ''), i === 0 && path === '~' ? [glyph('home'), label] : label, null, () => desk.navigate(path));
          if (last) b.setAttribute('aria-current', 'location');
          return i ? [glyph('chevron_right', 'fd-crumb-sep'), b] : [b];
        })
      );
      // A long path keeps its tail in view; the cut head fades out.
      crumbs.classList.remove('is-cut');
      crumbs.classList.toggle('is-cut', crumbs.scrollWidth > crumbs.clientWidth + 1);
    }

    function rowBody(entry, cls) {
      if (state.view === 'grid') return h('div', cls.replace('fd-row', 'fd-tile'), [h('span', 'fd-thumb', thumb(entry)), h('span', 'fd-tile-name', entry.name)]);
      const k = K(entry);
      const icon = glyph(k.g, 'fd-kind');
      icon.style.color = k.tint;
      const where = state.path === 'recent:' || state.path === 'trash:' ? h('span', 'fd-where', parentLabel(entry)) : null;
      return h('div', cls, [
        icon,
        h('span', 'fd-name', [h('span', 'fd-name-text', entry.name), where]),
        h('span', 'fd-col-size', entry.dir ? `${entry.kids.length} ${entry.kids.length === 1 ? 'item' : 'items'}` : fmtSize(entry.size)),
        h('span', 'fd-col-when', entry.when),
      ]);
    }
    function rowFor(entry, i) {
      const isSel = state.sel.has(entry.path);
      const cls = 'fd-row' + (isSel ? ' is-selected' : '') + (i === state.cursor ? ' is-cursor' : '') + (entry.fresh ? ' is-fresh' : '');
      const row = rowBody(entry, cls);
      row.id = listbox.id + '-' + i;
      row.setAttribute('role', 'option');
      row.setAttribute('aria-selected', isSel ? 'true' : 'false');
      row.addEventListener('pointerdown', (e) => {
        if (e.button === 2) return;
        e.preventDefault();
        listbox.focus({ preventScroll: true });
        desk.click(i, e);
      });
      row.addEventListener('dblclick', () => desk.openEntry(entry));
      row.addEventListener('contextmenu', (e) => {
        e.preventDefault();
        e.stopPropagation();
        if (!state.sel.has(entry.path)) desk.selectOnly(i);
        state.cursor = i;
        paintSelection();
        desk.openItemMenu(localPoint(el, e), false);
      });
      return row;
    }

    function renderList() {
      const list = desk.entries();
      browse.classList.toggle('is-grid', state.view === 'grid');
      header.hidden = state.view === 'grid';
      header.lastChild.textContent = state.path === 'trash:' ? 'Trashed' : state.path === 'recent:' ? 'Used' : 'Modified';
      listbox.replaceChildren(...list.map(rowFor));
      listbox.setAttribute('aria-label', nameOfPath(state.path) + ', ' + desk.countText());
      empty.replaceChildren();
      if (!list.length) {
        const g = glyph(state.path === 'trash:' ? 'trash' : 'folder', 'fd-empty-g');
        empty.append(g, h('p', null, state.path === 'trash:' ? 'The Trash is empty' : 'This folder is empty'));
      }
      list.forEach((e) => delete e.fresh);
      paintSelection();
    }

    function paintSelection() {
      const rows = Array.from(listbox.children);
      const list = desk.entries();
      rows.forEach((row, i) => {
        const e = list[i];
        if (!e) return;
        const on = state.sel.has(e.path);
        row.classList.toggle('is-selected', on);
        row.classList.toggle('is-cursor', i === state.cursor);
        row.setAttribute('aria-selected', on ? 'true' : 'false');
      });
      if (rows[state.cursor]) {
        listbox.setAttribute('aria-activedescendant', rows[state.cursor].id);
        ensureVisible(listbox, rows[state.cursor]);
      } else listbox.removeAttribute('aria-activedescendant');
      countEl.textContent = desk.countText();
    }

    function renderHints() {
      hintsEl.replaceChildren(
        keycaps(['Space'], 'Quick Look'),
        state.shelfOpen ? keycaps(['Ctrl', 'D'], 'Add to shelf') : keycaps(['Ctrl', 'A'], 'Select all'),
        keycaps(['Ctrl', 'L'], 'Type a path')
      );
    }

    function render() {
      el.classList.toggle('has-shelf', state.shelfOpen);
      el.classList.toggle('is-searching', !!state.search);
      el.classList.toggle('is-scanning', state.scanning);
      renderSidebar();
      renderToolbar();
      renderList();
      desk.renderShelf();
      renderHints();
      desk.renderJobs();
    }

    function setView(v) {
      state.view = v;
      renderList();
      renderToolbar();
      say(v === 'grid' ? 'Grid: thumbnails from the freedesktop cache, shared with other file managers.' : 'List: name, size and when it changed.');
      listbox.focus({ preventScroll: true });
    }

    Object.assign(desk, { renderSidebar, renderToolbar, renderList, paintSelection, render, setView });
  };
})();
