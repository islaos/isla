// The Desk's scanner view: eSCL settings, the glass with Preview and pages, saved as a PDF or images.
(function () {
  'use strict';

  const FX = window.IslaFiles;
  const { glyph, h, reduced } = window.Isla;
  const { F, KB, MB, Store, button, paper, tidy } = FX;

  FX.deskScan = (desk) => {
    const { state, say, scanHost } = desk;

    // ScanView.qml: eSCL scanners on the network, driven directly. Settings
    // on the left, the glass on the right: Preview, then pages, saved as one
    // PDF or one image per page.
    let scan = null;
    function openScan() {
      desk.closeSearch(false);
      state.scanning = true;
      const folder = !desk.isVirtual() && Store.get(state.path) && Store.get(state.path).dir ? state.path : '~/Documents';
      scan = { mode: 'Color', dpi: '300', format: 'PDF', name: 'scan_2026-10-05', folder, pages: [], preview: false, busy: '', shown: -1 };
      renderScan();
      desk.render();
      say('Office scanner, found on the network. It speaks eSCL, so there are no drivers to install.');
      scanHost.querySelector('button.is-accent, button').focus({ preventScroll: true });
    }
    function closeScan(focus) {
      if (!state.scanning) return;
      state.scanning = false;
      scan = null;
      scanHost.replaceChildren();
      desk.render();
      if (focus) desk.refocus();
    }
    function renderScan() {
      if (!scan) return;
      const s = scan;
      const seg = (label, values, key) => {
        const wrap = h('div', 'fd-segctl');
        wrap.setAttribute('role', 'radiogroup');
        wrap.setAttribute('aria-label', label);
        values.forEach((v) => {
          const b = button('fd-segctl-b', v, null, () => {
            s[key] = v;
            renderScan();
            scanHost.querySelector(`[aria-label="${label}"] [aria-checked="true"]`).focus({ preventScroll: true });
          });
          b.setAttribute('role', 'radio');
          b.setAttribute('aria-checked', s[key] === v ? 'true' : 'false');
          wrap.append(b);
        });
        return wrap;
      };
      const name = h('input', 'fd-field');
      name.value = s.name;
      name.setAttribute('aria-label', 'Name');
      name.addEventListener('input', () => (s.name = name.value));
      name.addEventListener('keydown', (e) => e.stopPropagation());
      const field = (label, control) => h('label', 'fd-scanfield', [h('span', null, label), control]);
      const settings = h('div', 'fd-scan-set', [
        field('Scanner', h('span', 'fd-scan-dev', [glyph('scanner'), h('span', null, [h('b', null, 'Office scanner'), h('small', null, 'eSCL on the network, ready')])])),
        field('Color', seg('Color', ['Color', 'Gray', 'Black and white'], 'mode')),
        field('Resolution (dpi)', seg('Resolution (dpi)', ['150', '300', '600'], 'dpi')),
        field('Save as', seg('Save as', ['PDF', 'JPEG', 'PNG'], 'format')),
        field('Name', name),
        field('Into', h('span', 'fd-scan-into', [glyph('folder'), tidy(s.folder).replace(/^~\//, '').split('/').join(' / ') || 'Home'])),
      ]);
      const glass = h('div', 'fd-glass' + (s.mode === 'Gray' ? ' is-gray' : s.mode === 'Black and white' ? ' is-bw' : ''));
      if (s.busy) glass.append(h('div', 'fd-glass-busy', [h('span', 'fd-spin'), h('span', null, s.busy)]));
      else if (s.shown >= 0) glass.append(h('div', 'fd-glass-page', [paper('pdf'), h('span', 'fd-glass-tag', 'Page ' + (s.shown + 1))]));
      else if (s.preview) glass.append(h('div', 'fd-glass-page is-preview', [paper('pdf'), h('span', 'fd-glass-tag', 'Preview, 75 dpi')]));
      else glass.append(h('p', 'fd-glass-hint', 'Put the page on the glass, then Preview to see it or Scan to keep it'));
      const strip = h(
        'div',
        'fd-scan-pages',
        s.pages.map((pg, i) => {
          const b = button('fd-scan-page' + (s.shown === i ? ' is-on' : ''), [paper('pdf'), h('span', null, 'Page ' + (i + 1))], 'Show page ' + (i + 1), () => {
            s.shown = i;
            renderScan();
          });
          return b;
        })
      );
      const busy = !!s.busy;
      const previewBtn = button('fd-pillbtn', [glyph('eye'), 'Preview'], null, () => run(true));
      const scanBtn = button('fd-pillbtn is-accent', [glyph('scanner'), s.pages.length ? `Scan page ${s.pages.length + 1}` : 'Scan'], null, () => run(false));
      previewBtn.disabled = scanBtn.disabled = busy;
      const actions = [previewBtn, scanBtn];
      if (s.pages.length) {
        const discard = button('fd-pillbtn', 'Discard', null, () => {
          s.pages = [];
          s.shown = -1;
          renderScan();
          say('Discarded the scanned pages.');
        });
        const saveLabel = s.format === 'PDF' ? `Save ${s.pages.length === 1 ? 'PDF' : s.pages.length + '-page PDF'}` : `Save ${s.pages.length} ${s.pages.length === 1 ? 'image' : 'images'}`;
        const save = button('fd-pillbtn is-accent', saveLabel, null, () => saveScan());
        discard.disabled = save.disabled = busy;
        actions.splice(0, 2, discard, previewBtn, scanBtn, save);
        scanBtn.classList.remove('is-accent');
      }
      scanHost.replaceChildren(
        h('div', 'fd-scan', [
          h('div', 'fd-scan-head', [h('b', null, 'Scan'), button('fd-icon', glyph('close'), 'Close the scanner', () => closeScan(true))]),
          h('div', 'fd-scan-grid', [settings, h('div', 'fd-scan-right', [glass, strip, h('div', 'fd-scan-actions', actions)])]),
        ])
      );
      function run(preview) {
        s.busy = preview ? 'Previewing' : `Scanning page ${s.pages.length + 1}, ${s.dpi} dpi`;
        renderScan();
        say(s.busy + '...');
        setTimeout(() => {
          if (scan !== s) return;
          s.busy = '';
          if (preview) {
            s.preview = true;
            s.shown = -1;
            say('Preview on the glass. Scan keeps the page at full resolution.');
          } else {
            s.pages.push({});
            s.shown = s.pages.length - 1;
            say(`Scanned page ${s.pages.length}. Scan again for the next page, or save.`);
          }
          renderScan();
          const next = scanHost.querySelector('.fd-scan-actions button.is-accent');
          if (next) next.focus({ preventScroll: true });
        }, reduced() ? 200 : preview ? 1000 : 1500);
      }
    }
    function saveScan() {
      const s = scan;
      const dir = Store.get(s.folder);
      const base = (s.name || 'scan').replace(/\//g, '-');
      const made = [];
      if (s.format === 'PDF') {
        const name = Store.has(dir, base + '.pdf') ? Store.freeName(dir, base + '.pdf') : base + '.pdf';
        made.push(F(name, 180 * KB * s.pages.length, 'Now', FX.tick(), { pages: s.pages.length }));
      } else {
        s.pages.forEach((_, i) => {
          const want = `${base}_${i + 1}.${s.format === 'JPEG' ? 'jpg' : 'png'}`;
          made.push(F(Store.has(dir, want) ? Store.freeName(dir, want) : want, 1.4 * MB, 'Now', FX.tick(), { scene: 'plan', dims: '2480 x 3508' }));
        });
      }
      made.forEach((m) => {
        m.fresh = true;
        Store.put(dir, m);
      });
      Store.changed();
      const n = s.pages.length;
      closeScan(false);
      desk.navigate(s.folder, { select: made.map((m) => dir.path + '/' + m.name), quiet: true });
      desk.refocus();
      say(`Saved ${made.length === 1 ? made[0].name : made.length + ' images'} (${n} ${n === 1 ? 'page' : 'pages'}) into ${dir.name}.`);
    }

    Object.assign(desk, { openScan, closeScan });
  };
})();
