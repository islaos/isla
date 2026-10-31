// The Settings app the pill grows into (Super+Shift+comma): the sidebar, the section's heading and its page, the toast, and its manifest.
(function () {
  'use strict';

  const { Views, h, rv } = window.Isla;
  const P = window.IslaParts;
  const { ALL, resolve, sidebar } = P.stFrame;

  // control/parts/CardToast.qml: one line at the foot of the main area.
  function toaster(el) {
    let timer = 0;
    return (text) => {
      el.textContent = text;
      el.classList.add('is-on');
      clearTimeout(timer);
      timer = setTimeout(() => el.classList.remove('is-on'), 2400);
    };
  }

  // The context every page builds with. `s` holds every control's state
  // while the view lives; `later` and `every` end with the page.
  function context(d, S, api) {
    const timers = [];
    return {
      s: S,
      timers,
      emit: (ev) => d.onEvent && d.onEvent(ev),
      state: (id, defaults) => S[id] || (S[id] = defaults()),
      later(fn, ms) {
        timers.push(setTimeout(fn, ms));
      },
      every(fn, ms) {
        const t = setInterval(fn, ms);
        timers.push(t);
        return t;
      },
      toast: (text) => api.toast(text),
      go: (id) => api.show(id),
      redraw: () => api.redraw(),
    };
  }

  // Brings the page in on its groups' stagger (Reveal.qml), or at once.
  function enter(page, still) {
    if (still || window.Isla.reduced()) return;
    page.classList.add('st-enter');
    void page.offsetWidth;
    page.classList.remove('st-enter');
  }

  function frameKeys(el, c, step) {
    el.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && !e.defaultPrevented) {
        e.preventDefault();
        c.emit({ type: 'close' });
      } else if (e.ctrlKey && (e.key === 'PageDown' || e.key === 'PageUp' || e.key === 'Tab')) {
        e.preventDefault();
        step(e.key === 'PageUp' || (e.key === 'Tab' && e.shiftKey) ? -1 : 1);
      }
    });
  }

  // SettingsAppView.qml: the island grown to 1000 x 660 (radius 28), the
  // 240 px sidebar 12 in, and the page at most 640 wide under its heading.
  Views.settings = (d) => {
    const S = { page: 'network', query: '', dark: d.dark === undefined ? true : !!d.dark, wallpaper: d.wallpaper || null };
    const api = {};
    const c = context(d, S, api);
    const side = sidebar((id) => api.show(id), () => c.emit({ type: 'close' }));
    const heading = h('h2', 'st-heading');
    const scroll = h('div', 'st-scroll');
    const toast = h('div', 'st-toast');
    toast.setAttribute('role', 'status');
    const main = h('div', 'st-main', [rv(heading, 80, '0.97'), scroll, toast]);
    const el = h('div', 'i-view-inner st', [side.el, main]);
    el.setAttribute('role', 'group');
    el.setAttribute('aria-label', 'Settings');
    api.toast = toaster(toast);

    // Timers belong to the section: a redraw keeps them, leaving ends them.
    function build(id, still) {
      if (!still) {
        c.timers.splice(0).forEach((t) => {
          clearTimeout(t);
          clearInterval(t);
        });
      }
      S.page = id;
      const page = P.stPages[id](c);
      scroll.replaceChildren(page);
      if (still) page.classList.add('st-still');
      enter(page, still);
    }
    api.show = (id, query) => {
      if (!P.stPages[id]) return;
      if (query !== undefined) S.query = query;
      if (id === S.page && scroll.firstChild && query === undefined) return;
      heading.textContent = ALL.find((s) => s.id === id).title;
      side.mark(id);
      toast.classList.remove('is-on');
      build(id, false);
      scroll.scrollTop = 0;
    };
    // The section again on its new state, where it was and with the focus
    // on the control that had it.
    api.redraw = () => {
      const top = scroll.scrollTop;
      const key = document.activeElement && el.contains(document.activeElement) ? document.activeElement.dataset.k : null;
      build(S.page, true);
      scroll.scrollTop = top;
      const back = key && scroll.querySelector(`[data-k="${key}"]`);
      if (back) back.focus({ preventScroll: true });
    };
    const step = (dir) => {
      const i = ALL.findIndex((s) => s.id === S.page);
      api.show(ALL[(i + dir + ALL.length) % ALL.length].id);
    };
    frameKeys(el, c, step);

    const first = resolve(d.open) || { page: 'network' };
    api.show(first.page, first.query);
    return {
      el,
      w: 1000,
      h: 660,
      radius: 28,
      reveal(target) {
        const to = resolve(target);
        if (to) api.show(to.page, to.query === undefined ? undefined : to.query);
      },
      refresh: () => api.redraw(),
      get page() {
        return S.page;
      },
    };
  };

  if (window.IslaApps) {
    window.IslaApps.register({
      id: 'settings',
      name: 'Settings',
      icon: 'assets/img/icons/settings.svg',
      keys: ['Super', 'Shift', ','],
    });
  }
})();
