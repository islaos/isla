// The "try it" section: the playground story (storybook/src/playground/Demo.stories.jsx) in a frame,
// scaled to fit a 5:3 stage. The frame is built only when the section nears the viewport (or on a click
// with data saver on), so the design system's bundle costs nothing before then. Below 900px the stage
// keeps its poster and a note. Talks to the story by postMessage (docs/site/content/try-it.md). Runs after page.js.
(function () {
  'use strict';

  const { $ } = window.Respiro;
  const { t } = window.I18N;
  const stage = $('#try-stage');
  if (!stage) return;
  const desk = $('#try-desk');
  const go = $('#try-go');
  const busy = $('#try-busy');
  const fail = $('#try-fail');
  const fs = $('#try-fs');
  const fsText = $('#try-fs-t');
  const root = document.documentElement;

  const W = 1200;
  const H = 720;
  const STORY = 'playground-demo--demo';
  // Our own design site in production; the local Storybook build (port 8816) while developing.
  const local = ['localhost', '127.0.0.1'].includes(location.hostname);
  const origin = local ? `http://${location.hostname}:8816` : 'https://design.islaos.org';
  const wide = window.matchMedia('(min-width: 900px)');
  const theme = () => (root.dataset.theme === 'dark' ? 'dark' : 'light');

  let frame = null;
  let started = false;
  let byClick = false;
  let timer = 0;

  const set = (state) => {
    stage.dataset.state = state;
    busy.hidden = state !== 'loading';
    fail.hidden = state !== 'failed';
    fs.hidden = state !== 'live' || !document.fullscreenEnabled;
  };

  // Fits the 1200x720 desk inside the stage, centred; in fullscreen the stage is the screen.
  function fit() {
    const w = stage.clientWidth;
    const h = stage.clientHeight;
    const s = Math.min(w / W, h / H);
    const x = (w - W * s) / 2;
    const y = (h - H * s) / 2;
    desk.style.transform = `translate(${x.toFixed(2)}px, ${y.toFixed(2)}px) scale(${s.toFixed(4)})`;
  }
  new ResizeObserver(fit).observe(stage);

  function send(msg) {
    if (frame && frame.contentWindow) frame.contentWindow.postMessage(msg, origin);
  }

  function start() {
    if (started || !wide.matches) return;
    started = true;
    set('loading');
    desk.hidden = false;
    fit();
    frame = document.createElement('iframe');
    frame.title = t('try.frame');
    frame.setAttribute('sandbox', 'allow-scripts allow-same-origin');
    frame.setAttribute('referrerpolicy', 'no-referrer');
    frame.src = `${origin}/iframe.html?id=${STORY}&viewMode=story&globals=islaTheme:${theme()}`;
    desk.replaceChildren(frame);
    // The story posts "ready" once the desk is up; without it in 20 s, offer another go.
    clearTimeout(timer);
    timer = setTimeout(() => {
      if (stage.dataset.state === 'loading') set('failed');
    }, 20000);
  }

  window.addEventListener('message', (e) => {
    if (!frame || e.origin !== origin || e.source !== frame.contentWindow) return;
    if (!e.data || e.data.type !== 'isla-demo-ready') return;
    clearTimeout(timer);
    set('live');
    send({ type: 'isla-theme', theme: theme() });
    // A click is a gesture, so the keys can work at once; a scroll-in load waits for the visitor's own click.
    if (byClick) frame.focus();
  });

  new MutationObserver(() => send({ type: 'isla-theme', theme: theme() })).observe(root, {
    attributes: true,
    attributeFilter: ['data-theme'],
  });

  go.addEventListener('click', () => {
    byClick = true;
    start();
  });
  $('#try-retry').addEventListener('click', () => {
    started = false;
    byClick = true;
    desk.replaceChildren();
    start();
  });

  // Fullscreen: Esc steps back inside the island, so ask the browser to hand it over where it can;
  // the button always leaves.
  fs.addEventListener('click', () => {
    if (document.fullscreenElement) {
      document.exitFullscreen();
      return;
    }
    stage
      .requestFullscreen()
      .then(() => {
        if (navigator.keyboard && navigator.keyboard.lock) navigator.keyboard.lock(['Escape']).catch(() => {});
        if (frame) frame.focus();
      })
      .catch(() => {});
  });
  document.addEventListener('fullscreenchange', () => {
    const on = document.fullscreenElement === stage;
    fs.setAttribute('aria-pressed', String(on));
    fsText.textContent = on ? t('try.fsExit') : t('try.fs');
    if (!on && navigator.keyboard && navigator.keyboard.unlock) navigator.keyboard.unlock();
    fit();
  });

  // Load when the section is close, unless the visitor asked the browser to save data.
  const saving = navigator.connection && navigator.connection.saveData;
  if (!saving && 'IntersectionObserver' in window) {
    const io = new IntersectionObserver(
      (es) => {
        if (!es.some((e) => e.isIntersecting)) return;
        io.disconnect();
        start();
      },
      { rootMargin: '600px 0px' },
    );
    io.observe(stage);
  }
  wide.addEventListener('change', () => {
    if (wide.matches && !saving) start();
  });
})();
