/*
 * Wires the page: the hero island (a tour of every state, then the page
 * navigation once you scroll), one island per feature stage, the accent
 * picker, the spring graph and the tagline reveal.
 */
(function () {
  'use strict';

  const { Island, Spring, Ticker, applyPalette, reduced } = window.Isla;
  const $ = (sel, root) => (root || document).querySelector(sel);
  const $$ = (sel, root) => Array.from((root || document).querySelectorAll(sel));
  const canvas = $('#spring-graph');
  const readout = $('#graph-readout');
  let hz = 155;

  /* ------------------------------------------------------------ shared data */

  const TRACKS = {
    happen: { title: 'Let It Happen', artist: 'Tame Impala', tone: '#4a5a2c', pos: 75, len: 467 },
    eventually: { title: 'Eventually', artist: 'Tame Impala', tone: '#6a2f4f', pos: 12, len: 318 },
  };

  // Placeholder apps. `ws` is the workspace an open app lives on.
  const appList = () => [
    { name: 'Google Chrome', comment: 'Web Browser', icon: 'chrome', tone: '#5b9cf5', open: true, ws: 0 },
    { name: 'Slack', comment: 'Slack Client for Linux', icon: 'slack', tone: '#36c5f0', open: true, ws: 1 },
    { name: 'Zathura', comment: 'Minimalistic document viewer', icon: 'document', tone: '#e6e6e6', open: true, ws: 2 },
    { name: 'Spotify', comment: 'Music Player', icon: 'spotify', tone: '#1ed760', open: false },
    { name: 'Files', comment: 'Browse, search and print files', icon: 'folder', tone: '#62a0ea', open: false },
    { name: 'btop++', comment: 'System Monitor', icon: 'chart', tone: '#ef5350', open: false },
    { name: 'GTK Settings', comment: 'Adjust Look and Feel', icon: 'palette', tone: '#c061cb', open: false },
    { name: 'Sunshine', comment: 'Self hosted game stream host', icon: 'monitor', tone: '#f6a33a', open: false },
    { name: 'Terminal', comment: 'Use the command line', icon: 'console', tone: '#d0d0d0', open: false },
  ];

  const NOTES = [
    {
      summary: 'Release channel',
      body: 'The 2.4 build passed on staging. Can someone promote it to production before 18:00?',
      actions: ['Reply', 'Mark as read'],
      icon: 'slack',
      tone: '#36c5f0',
    },
    {
      summary: 'Design review in 10 minutes',
      body: 'Room 3, or join the call from the invite.',
      actions: ['Join call', 'Snooze'],
      icon: 'calendar',
      tone: '#62a0ea',
    },
    {
      summary: 'Rebuild finished',
      body: 'nixos-rebuild switched to generation 412 in 48 seconds.',
      actions: ['Show log', 'Dismiss'],
      icon: 'snowflake',
      tone: '#7eb6ff',
    },
  ];

  const now = () => {
    const d = new Date();
    return String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
  };
  const today = () => new Date().toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' });

  const wait = (ms) => new Promise((r) => setTimeout(r, ms));

  // Fits an island into its container: never wider than the room it has,
  // and never below `min` (0.4 unless a state is wider than a phone allows).
  function fitScale(container, widest, max, min) {
    const room = container.clientWidth - 16;
    return Math.max(min || 0.4, Math.min(max, room / (widest + 18)));
  }

  /* ------------------------------------------------------------ hero island */

  const topHost = $('#topisla');
  const hero = $('.hero');
  const SECTIONS = [
    { id: 'launcher', label: 'Launcher' },
    { id: 'notifications', label: 'Notifications' },
    { id: 'screenshots', label: 'Screenshots' },
    { id: 'music', label: 'Music' },
    { id: 'whatsapp', label: 'WhatsApp' },
    { id: 'files', label: 'Isla Files' },
    { id: 'attach', label: 'Attach in WhatsApp' },
    { id: 'tray', label: 'Tray menus' },
    { id: 'screens', label: 'Every screen' },
    { id: 'theming', label: 'Theming' },
    { id: 'lighter', label: 'Lighter' },
    { id: 'built', label: 'How it is built' },
  ];
  const goTo = (id) => document.getElementById(id).scrollIntoView({ behavior: reduced() ? 'auto' : 'smooth' });

  // In the hero the island is shown large; each state gets the biggest scale
  // that still fits the viewport, so the resting pill stays full size on a
  // phone and only the wide states shrink. As navigation it is life size,
  // unless a phone is narrower than one workspace per section.
  const heroFit = (width) => {
    const w = window.innerWidth;
    if (tour.mode === 'nav') return Math.min(1, (w - 16) / (width + 18));
    const max = w <= 640 ? 1 : w <= 1080 ? 1.15 : 1.3;
    return Math.min(max, (w - 16) / (width + 18));
  };

  const top = new Island(topHost, { fit: heroFit });
  const tourButtons = $$('.tour-states button');
  const tourToggle = $('#tour-toggle');
  const tour = { playing: !reduced(), step: 0, token: 0, hovering: false, mode: 'hero', manual: null };

  let heroApps = appList();
  top.define('compact', { time: now() });
  top.define('nav', {
    view: 'compact',
    time: now(),
    workspaces: SECTIONS.map((s, i) => ({ label: i + 1, title: s.label })),
    onPick: (i) => goTo(SECTIONS[i].id),
  });
  // The app pills open their own section here, as they open the app there.
  top.define('expanded', {
    time: now(),
    date: today(),
    track: TRACKS.happen,
    onApp: (id) => goTo({ whatsapp: 'whatsapp', spotify: 'music', files: 'files' }[id]),
  });
  top.define('volume', { level: 0.42 });
  const LAYOUTS = [
    ['US', 'English (US)'],
    ['BR', 'Portuguese (Brazil)'],
  ];
  let heroLayout = 0;
  top.define('layout', { code: LAYOUTS[0][0], name: LAYOUTS[0][1] });
  const nextLayout = () => {
    heroLayout = (heroLayout + 1) % LAYOUTS.length;
    top.views.layout.setLayout(...LAYOUTS[heroLayout]);
  };
  top.define('peek', { track: TRACKS.eventually });
  top.define('notification', {
    notification: Object.assign({ waiting: 2, when: 'now' }, NOTES[0]),
    interactive: true,
    onAction: () => {
      stopTour();
      top.show('compact');
      markState('compact');
    },
  });
  const heroLauncher = top.define('launcher', {
    apps: heroApps,
    interactive: true,
    onPick: (app) => {
      top.show('compact');
      markState('compact');
      if (app.open) top.views.compact.strip.setActive(app.ws);
      document.activeElement && document.activeElement.blur();
    },
    onDismiss: () => {
      top.show('compact');
      markState('compact');
    },
  });
  top.define('spotify', { track: TRACKS.happen });
  top.show('compact');
  top.settle();

  // The tour, one state after another. Each step returns how long it holds.
  const STEPS = [
    { name: 'compact', run: () => (top.music(false), top.show('compact'), 1600) },
    { name: 'music', run: () => (top.show('compact'), top.music(true), 2400) },
    { name: 'music', run: () => (top.show('peek'), 2400) },
    { name: 'expanded', run: () => (top.show('expanded'), 3400) },
    {
      name: 'volume',
      run: () => {
        top.views.volume.setLevel(0.42);
        top.show('volume');
        setTimeout(() => tour.mode === 'hero' && top.views.volume.setLevel(0.7), 700);
        return 2400;
      },
    },
    { name: 'layout', run: () => (nextLayout(), top.show('layout'), 2000) },
    { name: 'notification', run: () => (top.show('notification'), 3800) },
    {
      name: 'launcher',
      run: (token) => {
        heroLauncher.setQuery('');
        top.show('launcher');
        (async () => {
          await wait(1200);
          for (const ch of 's') {
            if (token !== tour.token) return;
            heroLauncher.setQuery(heroLauncher.input.value + ch);
            await wait(260);
          }
          await wait(500);
          if (token === tour.token) heroLauncher.move(1);
        })();
        return 4400;
      },
    },
    { name: 'spotify', run: () => (top.show('spotify'), 3600) },
  ];

  let tourTimer = 0;
  function markState(name) {
    tourButtons.forEach((b) => b.setAttribute('aria-pressed', b.dataset.state === name ? 'true' : 'false'));
  }
  function runStep() {
    clearTimeout(tourTimer);
    if (!tour.playing || tour.hovering || tour.mode !== 'hero') return;
    const step = STEPS[tour.step % STEPS.length];
    const token = ++tour.token;
    markState(step.name);
    const hold = step.run(token);
    tourTimer = setTimeout(() => {
      if (token !== tour.token) return;
      tour.step = (tour.step + 1) % STEPS.length;
      runStep();
    }, hold);
  }
  function setPlaying(on) {
    tour.playing = on;
    tourToggle.textContent = on ? 'Pause the tour' : 'Play the tour';
    tourToggle.setAttribute('aria-pressed', on ? 'false' : 'true');
    if (on) runStep();
    else {
      tour.token++;
      clearTimeout(tourTimer);
    }
  }
  function stopTour() {
    if (tour.playing) setPlaying(false);
  }
  function showManual(name) {
    stopTour();
    tour.manual = name;
    markState(name);
    if (name === 'music') {
      top.show('compact');
      top.music(true);
      return;
    }
    if (name === 'compact') top.music(false);
    if (name === 'layout') nextLayout();
    if (name === 'volume') {
      top.views.volume.setLevel(0.42);
      top.show('volume');
      setTimeout(() => top.views.volume.setLevel(0.7), reduced() ? 0 : 500);
      return;
    }
    if (name === 'launcher') {
      heroLauncher.setQuery('');
      top.show('launcher');
      heroLauncher.input.focus({ preventScroll: true });
      return;
    }
    top.show(name);
  }

  tourButtons.forEach((b) => b.addEventListener('click', () => showManual(b.dataset.state)));
  tourToggle.addEventListener('click', () => setPlaying(!tour.playing));
  setPlaying(tour.playing);
  if (!tour.playing) markState('compact');
  // The closing button: back to the top, the tour playing from its start.
  $('#outro-tour').addEventListener('click', () => {
    tour.step = 0;
    tour.manual = null;
    setPlaying(true);
    window.scrollTo({ top: 0, behavior: reduced() ? 'auto' : 'smooth' });
  });

  // Hover opens the island after 110 ms and lets go 320 ms after the pointer
  // leaves, like IslaWindow.qml. A click on the resting pill opens it at once.
  let hoverIn = 0, hoverOut = 0;
  top.body.addEventListener('pointerenter', (e) => {
    if (e.pointerType !== 'mouse' || tour.mode !== 'hero') return;
    clearTimeout(hoverOut);
    hoverIn = setTimeout(() => {
      if (['compact', 'peek', 'volume', 'layout'].includes(top.current)) {
        tour.hovering = true;
        tour.token++;
        clearTimeout(tourTimer);
        top.show('expanded');
        markState('expanded');
      }
    }, 110);
  });
  top.body.addEventListener('pointerleave', (e) => {
    if (e.pointerType !== 'mouse' || tour.mode !== 'hero') return;
    clearTimeout(hoverIn);
    if (!tour.hovering) return;
    hoverOut = setTimeout(() => {
      tour.hovering = false;
      top.show('compact');
      markState('compact');
      if (tour.playing) {
        tour.step = 0;
        tourTimer = setTimeout(runStep, 1200);
      }
    }, 320);
  });
  top.body.addEventListener('click', () => {
    if (tour.mode === 'hero' && top.current === 'compact') showManual('expanded');
  });

  document.addEventListener('keydown', (e) => {
    const typing = e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement;
    if (e.key === '/' && !typing && tour.mode === 'hero') {
      e.preventDefault();
      showManual('launcher');
    } else if (e.key === 'Escape' && tour.mode === 'hero' && top.current !== 'compact' && !typing) {
      showManual('compact');
    }
  });

  // Past the hero, the island tucks in and becomes the page navigation:
  // one workspace per section, the lens on the one you are reading.
  function setMode(mode) {
    if (tour.mode === mode) return;
    tour.mode = mode;
    if (mode === 'nav') {
      tour.token++;
      clearTimeout(tourTimer);
      tour.hovering = false;
      if (document.activeElement === heroLauncher.input) heroLauncher.input.blur();
      top.show('nav');
      topHost.setAttribute('aria-label', 'Isla, page sections');
    } else {
      topHost.setAttribute('aria-label', 'Isla, live recreation');
      top.show(tour.manual && !tour.playing ? (tour.manual === 'music' ? 'compact' : tour.manual) : 'compact');
      if (tour.playing) {
        tour.step = 0;
        runStep();
      }
    }
  }
  new IntersectionObserver(
    ([entry]) => setMode(entry.isIntersecting || entry.boundingClientRect.top > 0 ? 'hero' : 'nav'),
    { threshold: 0 }
  ).observe($('.hero-sentinel'));

  const sectionObserver = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        const i = SECTIONS.findIndex((s) => s.id === entry.target.id);
        if (i >= 0) top.views.nav.strip.setActive(i);
      }
    },
    { rootMargin: '-45% 0px -50% 0px' }
  );
  SECTIONS.forEach((s) => sectionObserver.observe(document.getElementById(s.id)));

  // Keep the clock honest.
  setInterval(() => {
    $$('.i-c-clock', topHost).forEach((c) => (c.textContent = now()));
  }, 15000);

  /* ----------------------------------------------------------- stage helpers */

  const stages = [];
  const islands = [top];
  function stageIsland(id, widest, opts) {
    const host = document.getElementById(id);
    const stage = host.closest('.stage');
    const island = new Island(host, Object.assign({ scale: 1 }, opts));
    const fit = () => {
      const s = fitScale(stage, widest, 1, opts && opts.min);
      stage.style.setProperty('--s', s.toFixed(3));
      island.setScale(s);
      island.settle();
    };
    stages.push(fit);
    islands.push(island);
    return { island, stage, fit };
  }
  function onceVisible(el, fn, margin) {
    const io = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) {
          io.disconnect();
          fn();
        }
      },
      { rootMargin: margin || '0px 0px -30% 0px' }
    );
    io.observe(el);
  }

  /* ---------------------------------------------------------- launcher stage */

  {
    const { island, stage, fit } = stageIsland('isla-launcher', 580);
    const status = $('#launcher-status');
    const reopen = $('#launcher-reopen');
    const apps = appList();
    const compact = island.define('compact', { time: now() });
    const launcher = island.define('launcher', {
      apps,
      interactive: true,
      label: 'Search apps in the demo launcher',
      onPick: (app) => {
        island.show('compact');
        if (app.open) {
          compact.strip.setActive(app.ws);
          status.textContent = `Switched to ${app.name} on workspace ${app.ws + 1}. No second window.`;
        } else {
          const ws = Number($('.i-ws-cell.is-active', compact.el).textContent) - 1;
          app.open = true;
          app.ws = ws;
          status.textContent = `Opened ${app.name} on workspace ${ws + 1}. Search it again and Enter switches to it.`;
        }
        reopen.hidden = false;
        reopen.focus({ preventScroll: true });
      },
      onDismiss: () => {
        island.show('compact');
        status.textContent = 'Closed. The pill is back to rest.';
        reopen.hidden = false;
        reopen.focus({ preventScroll: true });
      },
    });
    const open = (focus) => {
      launcher.setQuery('');
      island.show('launcher');
      reopen.hidden = true;
      status.textContent = 'Type, use the arrow keys, press Enter.';
      if (focus) launcher.input.focus({ preventScroll: true });
    };
    island.show('compact');
    fit();
    reopen.addEventListener('click', () => open(true));
    island.body.addEventListener('click', () => island.current === 'compact' && open(true));
    onceVisible(stage, () => open(false));
  }

  /* ------------------------------------------------------ notification stage */

  {
    const { island, stage, fit } = stageIsland('isla-notification', 440);
    const status = $('#notification-status');
    const again = $('#notification-again');
    let index = 0;
    let timer = 0;
    let held = false;
    island.define('compact', { time: now() });
    const present = () => {
      clearTimeout(timer);
      if (index >= NOTES.length) {
        island.show('compact');
        status.textContent = 'All caught up. The pill tucked back in.';
        again.hidden = false;
        return;
      }
      island.define('notification', {
        notification: Object.assign({ waiting: NOTES.length - 1 - index, when: 'now' }, NOTES[index]),
        interactive: true,
        onAction: (label) => {
          status.textContent = `${label}. ${NOTES.length - 1 - index > 0 ? 'Next in the queue.' : ''}`;
          index++;
          present();
        },
      });
      island.show('notification');
      if (!reduced()) {
        timer = setTimeout(function tick() {
          if (held) {
            timer = setTimeout(tick, 1000);
            return;
          }
          index++;
          present();
        }, 7000);
      }
    };
    island.show('compact');
    fit();
    island.body.addEventListener('pointerenter', () => (held = true));
    island.body.addEventListener('pointerleave', () => (held = false));
    island.body.addEventListener('focusin', () => (held = true));
    island.body.addEventListener('focusout', () => (held = false));
    again.addEventListener('click', () => {
      again.hidden = true;
      index = 0;
      status.textContent = 'Act on the banner to see the queue move.';
      present();
      const first = $('.is-shown .i-n-action', island.body);
      if (first) first.focus({ preventScroll: true });
    });
    onceVisible(stage, () => setTimeout(present, reduced() ? 0 : 400));
  }

  /* ------------------------------------------------------------- music stage */

  {
    const { island, stage, fit } = stageIsland('isla-music', 580);
    const buttons = $$('[data-music]');
    island.define('compact', { time: now(), music: false, track: TRACKS.happen });
    island.define('peek', { track: TRACKS.eventually });
    island.define('spotify', { track: TRACKS.eventually });
    let peekTimer = 0;
    const mark = (n) => buttons.forEach((b) => b.setAttribute('aria-pressed', b.dataset.music === n ? 'true' : 'false'));
    const go = (n) => {
      clearTimeout(peekTimer);
      mark(n);
      if (n === 'compact') {
        island.show('compact');
        island.music(true);
      } else if (n === 'peek') {
        island.show('peek');
        peekTimer = setTimeout(() => go('compact'), 2600);
      } else island.show('spotify');
    };
    island.show('compact');
    fit();
    mark('');
    buttons.forEach((b) => b.addEventListener('click', () => go(b.dataset.music)));
    island.body.addEventListener('click', () => island.current === 'compact' && go('spotify'));
    onceVisible(stage, () => {
      go('compact');
      if (!reduced()) peekTimer = setTimeout(() => go('peek'), 1800);
    });
  }

  /* -------------------------------------------------------- screenshot stage */

  {
    const { island, stage, fit } = stageIsland('isla-shot', 440);
    const freeze = $('#freeze');
    const box = $('#freeze-box');
    const flash = $('#flash');
    const take = $('#shot-take');
    const status = $('#shot-status');
    const desk = $('.desk', stage);
    island.define('compact', { time: now() });
    island.show('compact');
    fit();
    let armed = false;
    let drag = null;
    let dismiss = 0;
    let held = false;

    const local = (e) => {
      const r = stage.getBoundingClientRect();
      return { x: Math.max(0, Math.min(r.width, e.clientX - r.left)), y: Math.max(0, Math.min(r.height, e.clientY - r.top)) };
    };
    const draw = (rect, isWindow) => {
      freeze.classList.add('has-box');
      box.classList.toggle('is-window', !!isWindow);
      Object.assign(box.style, { left: rect.x + 'px', top: rect.y + 'px', width: rect.w + 'px', height: rect.h + 'px' });
    };
    const arm = () => {
      clearTimeout(dismiss);
      armed = true;
      island.show('compact');
      freeze.classList.add('is-on');
      freeze.classList.remove('has-box');
      status.textContent = 'Frozen. Drag across the screen, or click a window. Esc cancels.';
    };
    const disarm = () => {
      armed = false;
      drag = null;
      freeze.classList.remove('is-on', 'has-box');
    };
    // The thumbnail: a copy of the desk, scaled so the picked region covers
    // the 48 px picture.
    const thumbnail = (rect) => {
      const pic = 48;
      const k = Math.max(pic / rect.w, pic / rect.h);
      const copy = desk.cloneNode(true);
      copy.className = 'thumb';
      copy.style.width = stage.clientWidth + 'px';
      copy.style.height = stage.clientHeight + 'px';
      const tx = -rect.x * k + (pic - rect.w * k) / 2;
      const ty = -rect.y * k + (pic - rect.h * k) / 2;
      copy.style.transform = `translate(${tx}px, ${ty}px) scale(${k})`;
      return copy;
    };
    const capture = (rect, what) => {
      disarm();
      flash.classList.remove('is-on');
      void flash.offsetWidth;
      flash.classList.add('is-on');
      island.define('notification', {
        notification: {
          summary: 'Screenshot captured',
          body: 'Copied, and saved to Pictures/Screenshots',
          actions: ['Edit', 'Folder'],
          picture: thumbnail(rect),
          when: 'now',
        },
        interactive: true,
        onAction: (label) => {
          clearTimeout(dismiss);
          island.show('compact');
          status.textContent =
            label === 'Edit'
              ? 'Edit opens the shot in Satty, to annotate and crop it.'
              : 'Folder opens Pictures/Screenshots in the file manager.';
          take.focus({ preventScroll: true });
        },
      });
      setTimeout(() => island.show('notification'), reduced() ? 0 : 160);
      status.textContent = `Took ${what}. It is on the clipboard and in Pictures/Screenshots.`;
      const tick = () => {
        if (held) {
          dismiss = setTimeout(tick, 1000);
          return;
        }
        island.show('compact');
      };
      clearTimeout(dismiss);
      dismiss = setTimeout(tick, 7000);
    };
    const windowAt = (p) => {
      const r = stage.getBoundingClientRect();
      const wins = $$('.win', desk).reverse();
      for (const w of wins) {
        const b = w.getBoundingClientRect();
        const rect = { x: b.left - r.left, y: b.top - r.top, w: b.width, h: b.height };
        if (p.x >= rect.x && p.x <= rect.x + rect.w && p.y >= rect.y && p.y <= rect.y + rect.h) return rect;
      }
      return null;
    };
    // The scripted run: a drag across the right-hand windows.
    const demo = () => {
      arm();
      const W = stage.clientWidth, H = stage.clientHeight;
      const from = { x: W * 0.53, y: H * 0.18 }, to = { x: W * 0.96, y: H * 0.6 };
      const t0 = performance.now();
      const step = (t) => {
        if (!armed) return;
        const p = Math.min(1, (t - t0) / 800);
        const e = 1 - Math.pow(1 - p, 3);
        const rect = { x: from.x, y: from.y, w: (to.x - from.x) * e, h: (to.y - from.y) * e };
        draw(rect);
        if (p < 1) requestAnimationFrame(step);
        else setTimeout(() => armed && capture(rect, 'a region'), 250);
      };
      setTimeout(() => requestAnimationFrame(step), 500);
    };

    freeze.addEventListener('pointerdown', (e) => {
      if (!armed) return;
      freeze.setPointerCapture(e.pointerId);
      drag = { start: local(e), rect: null };
    });
    freeze.addEventListener('pointermove', (e) => {
      if (!drag) return;
      const p = local(e);
      const s = drag.start;
      drag.rect = { x: Math.min(s.x, p.x), y: Math.min(s.y, p.y), w: Math.abs(p.x - s.x), h: Math.abs(p.y - s.y) };
      if (drag.rect.w > 4 || drag.rect.h > 4) draw(drag.rect);
    });
    freeze.addEventListener('pointerup', (e) => {
      if (!drag) return;
      const rect = drag.rect;
      const p = local(e);
      drag = null;
      if (rect && rect.w > 8 && rect.h > 8) return capture(rect, 'a region');
      const win = windowAt(p);
      if (win) {
        draw(win, true);
        setTimeout(() => capture(win, 'a window'), reduced() ? 0 : 180);
      } else capture({ x: 0, y: 0, w: stage.clientWidth, h: stage.clientHeight }, 'the whole screen');
    });
    take.addEventListener('click', (e) => {
      // From the keyboard there is no pointer to drag with: play the drag.
      if (e.detail === 0) demo();
      else arm();
    });
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && armed) {
        disarm();
        status.textContent = 'Cancelled. Nothing was saved.';
      }
    });
    island.body.addEventListener('pointerenter', () => (held = true));
    island.body.addEventListener('pointerleave', () => (held = false));
    island.body.addEventListener('focusin', () => (held = true));
    island.body.addEventListener('focusout', () => (held = false));
    onceVisible(stage, () => (reduced() ? null : demo()));
  }

  /* ---------------------------------------------------------- whatsapp stage */

  // Sample chats. Nobody here is real.
  const waChats = () => [
    {
      name: 'Climbing crew',
      initials: 'CC',
      tone: '#2f6150',
      time: '21:42',
      preview: 'Lia: Thursday at 7 works for me',
      unread: 3,
      sub: 'Lia, Marina, Theo, You',
      thread: [
        { from: 'Theo', text: 'Who is in for Thursday?', time: '21:12' },
        { from: 'Marina', text: 'Me, I booked the lead wall', time: '21:30' },
        { text: 'In. I will bring the rope', time: '21:35', out: true },
        { from: 'Lia', text: 'Thursday at 7 works for me', time: '21:42' },
      ],
    },
    {
      name: 'Marina',
      initials: 'M',
      tone: '#355f80',
      time: '21:40',
      preview: 'You: Bring the rope, I have the quickdraws',
      sub: 'online',
      thread: [
        { text: 'Are we still on for Thursday?', time: '21:31' },
        { text: 'Yes! Straight after work', time: '21:33', out: true },
        { text: 'I booked the lead wall for 7', time: '21:36' },
        { text: 'Lia and Theo are coming too', time: '21:36' },
        { text: 'Perfect', time: '21:39', out: true },
        { text: 'Bring the rope, I have the quickdraws', time: '21:40', out: true },
      ],
    },
    {
      name: 'Book club',
      initials: 'BC',
      tone: '#6e5233',
      time: '20:15',
      preview: 'Caio: Next one is Piranesi',
      unread: 1,
      sub: 'Ana, Caio, Marina, You',
      thread: [
        { from: 'Ana', text: 'Finished it on the bus, that ending', time: '19:58' },
        { text: 'Still two chapters to go, no spoilers', time: '20:02', out: true },
        { from: 'Caio', text: 'Next one is Piranesi', time: '20:15' },
      ],
    },
    {
      name: 'Flat 4B',
      initials: '4B',
      tone: '#54467a',
      time: '18:03',
      preview: 'Rafa: The water is back on',
      unread: 5,
      muted: true,
      sub: 'Joana, Rafa, You',
      thread: [
        { from: 'Joana', text: 'No water again?', time: '17:20' },
        { text: 'Same here, I called the building', time: '17:26', out: true },
        { from: 'Rafa', text: 'The water is back on', time: '18:03' },
      ],
    },
    {
      name: 'Theo',
      initials: 'T',
      tone: '#6b3f55',
      time: 'Yesterday',
      preview: 'Thanks for the map',
      sub: 'last seen today at 19:20',
      thread: [
        { text: 'Here is the map to the crag', time: '18:44', out: true },
        { text: 'Thanks for the map', time: '18:51' },
      ],
    },
    {
      name: 'Design crit',
      initials: 'DC',
      tone: '#455a32',
      time: 'Yesterday',
      preview: 'Ana: Moved to Friday, same room',
      sub: 'Ana, Caio, You',
      thread: [
        { from: 'Caio', text: 'Can we move the review?', time: '15:02' },
        { from: 'Ana', text: 'Moved to Friday, same room', time: '15:10' },
      ],
    },
  ];

  {
    const { island, stage, fit } = stageIsland('isla-whatsapp', 900);
    const toggle = $('#wa-toggle');
    const label = $('#wa-label');
    const foldBtn = $('#wa-fold');
    const foldLabel = $('#wa-fold-label');
    const switchBtn = $('#wa-switch');
    const status = $('#wa-status');
    let script = 0;
    island.define('compact', { time: now() });
    const wa = island.define('whatsapp', {
      chats: waChats(),
      current: 1,
      onEvent: (e) => {
        if (e.type === 'fold') {
          foldBtn.setAttribute('aria-pressed', e.folded ? 'true' : 'false');
          foldLabel.textContent = e.folded ? 'Unfold the list' : 'Fold the list';
          status.textContent = e.folded
            ? 'List folded. The four most recent chats sit in the header.'
            : 'List back. Sample chats, not real conversations.';
        } else if (e.type === 'switcher') {
          switchBtn.setAttribute('aria-pressed', e.open ? 'true' : 'false');
          if (e.open) status.textContent = 'Type a name, use the arrow keys, press Enter.';
        } else if (e.type === 'chat') {
          status.textContent = `Opened ${e.chat.name}.`;
        }
      },
    });
    island.show('compact');
    fit();
    const stopScript = () => clearTimeout(script);
    const set = (on) => {
      toggle.setAttribute('aria-pressed', on ? 'true' : 'false');
      label.textContent = on ? 'Close WhatsApp' : 'Open WhatsApp';
      foldBtn.disabled = !on;
      switchBtn.disabled = !on;
      if (!on) wa.closeSwitcher();
      island.show(on ? 'whatsapp' : 'compact');
      if (!on) status.textContent = 'Closed. WhatsApp keeps running, so messages still come in as notifications.';
    };
    toggle.addEventListener('click', () => {
      stopScript();
      set(island.current !== 'whatsapp');
    });
    foldBtn.addEventListener('click', () => {
      stopScript();
      wa.fold(!wa.folded);
    });
    switchBtn.addEventListener('click', () => {
      stopScript();
      if (wa.switcher) wa.closeSwitcher();
      else wa.openSwitcher(true);
    });
    island.body.addEventListener('pointerdown', stopScript);
    island.body.addEventListener('keydown', stopScript);
    island.body.addEventListener('click', () => {
      if (island.current === 'compact') {
        stopScript();
        set(true);
      }
    });
    onceVisible(stage, () => {
      script = setTimeout(() => {
        set(true);
        if (!reduced()) script = setTimeout(() => wa.fold(true), 2600);
      }, 500);
    });
  }

  /* ------------------------------------------------------------- files stage */

  {
    // The Desk is wider than a phone at 0.4; let it shrink to fit.
    const { island, stage, fit } = stageIsland('isla-files', 1040, { min: 0.3 });
    const toggle = $('#files-toggle');
    const label = $('#files-label');
    const status = $('#files-status');
    const chapters = $$('[data-chapter]');
    let script = 0;
    island.define('compact', { time: now() });
    const files = island.define('files', {
      onStatus: (text) => (status.textContent = text),
      onDismiss: () => set(false, true),
    });
    island.show('compact');
    fit();
    const mark = (name) => chapters.forEach((b) => b.setAttribute('aria-pressed', b.dataset.chapter === name ? 'true' : 'false'));
    function set(on, focus) {
      clearTimeout(script);
      toggle.setAttribute('aria-pressed', on ? 'true' : 'false');
      label.textContent = on ? 'Close Files' : 'Open Files';
      if (on === (island.current === 'files')) {
        if (on && focus) files.focus();
        return;
      }
      island.show(on ? 'files' : 'compact');
      if (on) {
        mark('browse');
        status.textContent = 'Files, grown out of the pill. Right-click a file, or start typing to search.';
        if (focus) files.focus();
      } else {
        mark('');
        status.textContent = 'Closed. Super+E opens it again where you left off.';
        if (focus) toggle.focus({ preventScroll: true });
      }
    }
    const RUN = {
      browse: () => files.browse(),
      look: () => files.quickLook('walkthrough.mp4'),
      search: () => files.search('pets', true),
      shelf: () => files.shelf(),
      print: () => files.print('lease_2026.pdf'),
      scan: () => files.scan(),
    };
    chapters.forEach((b) =>
      b.addEventListener('click', () => {
        set(true, false);
        mark(b.dataset.chapter);
        RUN[b.dataset.chapter]();
      })
    );
    toggle.addEventListener('click', () => set(island.current !== 'files', true));
    island.body.addEventListener('pointerdown', () => clearTimeout(script));
    island.body.addEventListener('click', () => island.current === 'compact' && set(true, true));
    onceVisible(stage, () => (script = setTimeout(() => set(true, false), 500)));
  }

  /* ------------------------------------------------------------ attach stage */

  {
    const { island, stage, fit } = stageIsland('isla-attach', 900);
    const toggle = $('#attach-toggle');
    const label = $('#attach-label');
    const status = $('#attach-status');
    const say = (text) => (status.textContent = text);
    let script = 0;
    const chats = [
      {
        name: 'Marina',
        initials: 'M',
        tone: '#355f80',
        time: '21:36',
        preview: 'And the hall, I want to see where the sofa goes',
        sub: 'online',
        thread: [
          { text: 'How was the visit? Is it the one?', time: '21:31' },
          { text: 'It is! Signed the lease this morning', time: '21:33', out: true },
          { text: 'Send me the photos of the new place', time: '21:36' },
          { text: 'And the hall, I want to see where the sofa goes', time: '21:36' },
        ],
      },
      ...waChats().filter((c) => c.name !== 'Marina'),
    ];
    const wa = island.define('whatsapp', {
      chats,
      current: 0,
      folded: true,
      h: 460,
      onAttach: () => (pick.isOpen ? cancel() : open(true)),
    });
    const plus = () => $('.wa-attach', wa.el);
    const mark = (on) => {
      wa.setAttaching(on);
      toggle.setAttribute('aria-pressed', on ? 'true' : 'false');
      label.textContent = on ? 'Cancel' : 'Attach files';
    };
    const pick = window.Isla.Files.picker({
      width: 900,
      previewHost: () => wa.el,
      onStatus: say,
      onCancel: () => {
        mark(false);
        say('Cancelled. WhatsApp is still open, right where it was.');
        plus().focus({ preventScroll: true });
      },
      onAttach: (list) => {
        mark(false);
        wa.send({ media: list.map((n) => () => window.Isla.Files.thumb(n)), time: now() });
        say(`Attached ${list.length} in the order you picked ${list.length === 1 ? 'it' : 'them'}. WhatsApp never closed.`);
        plus().focus({ preventScroll: true });
        const reply = list.some((n) => n.kind === 'video') ? 'The hall is perfect for the sofa' : 'Love the light in there';
        setTimeout(() => wa.send({ out: false, text: reply, time: now() }), reduced() ? 0 : 1400);
      },
    });
    island.root.append(pick.el);
    function open(focus) {
      clearTimeout(script);
      pick.open(focus);
      mark(true);
      say('Only what this chat takes, newest first. Space picks, P previews, Enter attaches.');
    }
    function cancel() {
      clearTimeout(script);
      pick.close();
      mark(false);
      say('Cancelled. WhatsApp is still open, right where it was.');
    }
    island.show('whatsapp');
    fit();
    island.settle();
    toggle.addEventListener('click', () => (pick.isOpen ? cancel() : open(true)));
    stage.addEventListener('pointerdown', () => clearTimeout(script));
    onceVisible(stage, () => {
      script = setTimeout(() => {
        open(false);
        if (reduced()) return;
        const names = ['kitchen_before.jpg', 'walkthrough.mp4', 'paint_samples.png'];
        const step = (i) => {
          if (i >= names.length || !pick.isOpen) return say('Three picks, numbered in order. Attach 3 sends them; WhatsApp stays open.');
          pick.select(names[i]);
          script = setTimeout(() => step(i + 1), 650);
        };
        script = setTimeout(() => step(0), 900);
      }, 700);
    });
  }

  /* -------------------------------------------------------------- tray stage */

  {
    const { island, stage, fit } = stageIsland('isla-tray', 420);
    const status = $('#tray-status');
    const reopen = $('#tray-reopen');
    let script = 0;
    const notifications = {
      label: 'Notifications',
      children: [
        { label: 'All new messages', radio: true, on: true },
        { label: 'Direct messages and mentions', radio: true, on: false },
        { label: 'Nothing', radio: true, on: false },
        { sep: true },
        { label: 'Pause for one hour' },
      ],
    };
    const SLACK = [
      { label: 'Show Slack' },
      { sep: true },
      notifications,
      { label: 'Start at login', check: true },
      { label: 'Check for updates' },
      { sep: true },
      { label: 'Quit Slack' },
    ];
    const view = island.define('expanded', {
      time: now(),
      date: today(),
      music: false,
      menus: { slack: SLACK },
      onMenu: (e) => {
        if (e.type === 'open') {
          status.textContent = 'Slack\u2019s menu, drawn by Isla. Notifications has a submenu.';
          reopen.hidden = true;
        } else if (e.type === 'drill') status.textContent = 'Drilled in. The back row or Esc returns.';
        else if (e.type === 'back') status.textContent = 'Back to the top level.';
        else if (e.type === 'run') {
          const entry = e.entry;
          if (entry.radio) {
            notifications.children.forEach((c) => c.radio && (c.on = c === entry));
            status.textContent = `Notifications: ${entry.label}. Picking an entry closes the menu.`;
          } else if (entry.check !== undefined) {
            entry.check = !entry.check;
            status.textContent = `Start at login is ${entry.check ? 'on' : 'off'} now.`;
          } else status.textContent = `${entry.label}. Slack takes it from here.`;
        } else if (e.type === 'close') {
          if (!/Notifications:|Start at login|Slack takes/.test(status.textContent)) status.textContent = 'Closed.';
          reopen.hidden = false;
        }
      },
    });
    island.show('expanded');
    fit();
    island.settle();
    // A click on the panel but outside the menu puts the menu away.
    island.body.addEventListener('click', (e) => {
      clearTimeout(script);
      if (view.menuApp && !e.target.closest('.i-menu, .i-tray-app')) view.closeMenu();
    });
    island.body.addEventListener('keydown', () => clearTimeout(script));
    reopen.addEventListener('click', () => view.openMenu('slack', true));
    onceVisible(stage, () => {
      script = setTimeout(() => {
        view.openMenu('slack');
        if (!reduced()) script = setTimeout(() => view.menuApp && $('.i-m-row[aria-haspopup]', island.body).click(), 1800);
      }, 600);
    });
  }

  /* ----------------------------------------------------------- screens stage */

  {
    const minimalBtn = $('#screens-minimal');
    const minimalLabel = $('#screens-minimal-label');
    const layoutBtn = $('#screens-layout');
    const status = $('#screens-status');
    const stage = $('.stage-screens');
    // Both monitors carry the pill at one scale, the largest at which the
    // full pill still fits the narrower screen with room to spare.
    const pills = [];
    const make = (id, workspaces) => {
      const host = document.getElementById(id);
      const screen = host.closest('.screen');
      const island = new Island(host, { scale: 1 });
      island.define('compact', { time: now(), music: true, workspaces: workspaces.map((n) => ({ label: n })) });
      island.define('minimal', { view: 'compact', minimal: true, time: now(), music: true });
      island.show('compact');
      pills.push({ island, screen });
      islands.push(island);
      return island;
    };
    const a = make('isla-screen-a', [1, 2, 3, 4]);
    const b = make('isla-screen-b', [5, 6]);
    const fitPills = () => {
      const s = Math.min(0.8, ...pills.map(({ island, screen }) => (screen.clientWidth - 24) / (island.views.compact.width + 18)));
      pills.forEach(({ island }) => {
        island.setScale(Math.max(0.4, s));
        island.settle();
      });
    };
    fitPills();
    stages.push(fitPills);
    // After the page-wide remeasure, which runs on the same promise later.
    document.fonts.ready.then(() => requestAnimationFrame(fitPills));
    const LAYOUTS = [
      ['US', 'English (US)'],
      ['BR', 'Portuguese (Brazil)'],
    ];
    let layout = 0;
    let minimal = false;
    let osd = 0;
    const layoutView = a.define('layout', { code: LAYOUTS[0][0], name: LAYOUTS[0][1] });
    const rest = () => (minimal ? 'minimal' : 'compact');
    minimalBtn.addEventListener('click', () => {
      minimal = !minimal;
      clearTimeout(osd);
      a.show(rest());
      b.show(rest());
      minimalBtn.setAttribute('aria-pressed', minimal ? 'true' : 'false');
      minimalLabel.textContent = minimal ? 'Full pill' : 'Minimal pill';
      status.textContent = minimal
        ? 'Minimal on both screens: the clock and what is playing.'
        : 'Full pill on both screens, each with its own workspaces.';
    });
    const switchLayout = () => {
      layout = (layout + 1) % LAYOUTS.length;
      layoutView.setLayout(...LAYOUTS[layout]);
      a.show('layout');
      status.textContent = `Layout ${LAYOUTS[layout][0]}, ${LAYOUTS[layout][1]}, on the screen you are using.`;
      clearTimeout(osd);
      osd = setTimeout(() => a.show(rest()), 1600);
    };
    layoutBtn.addEventListener('click', switchLayout);
    onceVisible(stage, () => !reduced() && setTimeout(switchLayout, 900));
    setInterval(() => $$('.i-c-clock', stage).forEach((c) => (c.textContent = now())), 15000);
  }

  /* ----------------------------------------------------------- theming stage */

  {
    const { island, fit } = stageIsland('isla-theming', 420);
    island.define('expanded', { time: now(), date: today(), track: TRACKS.happen });
    island.show('expanded');
    fit();
    island.settle();
    // GNOME's accent colors, which Adwaita dark hands to the palette file.
    const ACCENTS = [
      ['Blue', '#3584e4'],
      ['Teal', '#2190a4'],
      ['Green', '#3a944a'],
      ['Yellow', '#c88800'],
      ['Orange', '#ed5b00'],
      ['Red', '#e62d42'],
      ['Pink', '#d56199'],
      ['Purple', '#9141ac'],
      ['Slate', '#6f8396'],
    ];
    const box = $('#swatches');
    const readout = $('#swatch-readout');
    const pick = (i, focus) => {
      const [name, hex] = ACCENTS[i];
      const shown = applyPalette(hex);
      $$('.swatch', box).forEach((s, j) => {
        s.setAttribute('aria-checked', j === i ? 'true' : 'false');
        s.tabIndex = j === i ? 0 : -1;
        if (j === i && focus) s.focus();
      });
      readout.textContent =
        shown.toLowerCase() === hex.toLowerCase()
          ? `${name} ${hex} already holds 4.5:1 on black, so it is used as is.`
          : `${name} ${hex} is too dark on black. Isla lightens it to ${shown}.`;
      drawGraph();
    };
    ACCENTS.forEach(([name, hex], i) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'swatch';
      b.setAttribute('role', 'radio');
      b.setAttribute('aria-label', name);
      b.style.setProperty('--c', hex);
      b.addEventListener('click', () => pick(i));
      b.addEventListener('keydown', (e) => {
        const d = e.key === 'ArrowRight' || e.key === 'ArrowDown' ? 1 : e.key === 'ArrowLeft' || e.key === 'ArrowUp' ? -1 : 0;
        if (!d) return;
        e.preventDefault();
        pick((i + d + ACCENTS.length) % ACCENTS.length, true);
      });
      box.append(b);
    });
    pick(0);
  }

  /* ------------------------------------------------------------ spring graph */

  function simulate(response, damping, rate) {
    // Height spring, 32 px (compact) to 342 px (launcher), sampled per frame.
    const from = 32, to = 342;
    const s = new Spring(from, response, damping, 0.04);
    s.target = to;
    s.moving = true;
    const pts = [[0, 0]];
    let t = 0, peak = 0, settle = 0;
    const dt = 1 / rate;
    while (t < 1.2) {
      t += dt;
      if (s.moving) {
        s.step(dt);
        if (!s.moving) settle = t;
      }
      const n = (s.value - from) / (to - from);
      peak = Math.max(peak, n);
      pts.push([t, n]);
    }
    return { pts, peak, settle };
  }
  function curve(response, damping) {
    return simulate(response, damping, 2000).pts;
  }

  function drawGraph() {
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    const W = 640, H = 300;
    if (canvas.width !== W * dpr) {
      canvas.width = W * dpr;
      canvas.height = H * dpr;
    }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, W, H);
    const accent = getComputedStyle(document.documentElement).getPropertyValue('--accent').trim() || '#3584e4';
    const pad = { l: 40, r: 16, t: 24, b: 32 };
    const X = (t) => pad.l + (t / 1.2) * (W - pad.l - pad.r);
    const Y = (v) => pad.t + (1 - v / 1.15) * (H - pad.t - pad.b);
    ctx.font = '12px "Instrument Sans", sans-serif';
    ctx.lineWidth = 1;
    ctx.strokeStyle = 'rgba(255,255,255,0.08)';
    ctx.fillStyle = 'rgba(255,255,255,0.48)';
    for (const t of [0, 0.2, 0.4, 0.6, 0.8, 1, 1.2]) {
      ctx.beginPath();
      ctx.moveTo(X(t), pad.t);
      ctx.lineTo(X(t), H - pad.b);
      ctx.stroke();
      ctx.fillText(t.toFixed(1) + ' s', X(t) - 10, H - 10);
    }
    ctx.setLineDash([4, 4]);
    ctx.strokeStyle = 'rgba(255,255,255,0.3)';
    ctx.beginPath();
    ctx.moveTo(pad.l, Y(1));
    ctx.lineTo(W - pad.r, Y(1));
    ctx.stroke();
    ctx.setLineDash([]);
    ctx.fillText('target', 4, Y(1) + 4);
    ctx.fillText('start', 4, Y(0) + 4);

    const grow = simulate(0.5, 0.72, hz);
    const shrinkPts = curve(0.4, 0.88);
    const line = (pts, color, width) => {
      ctx.strokeStyle = color;
      ctx.lineWidth = width;
      ctx.beginPath();
      pts.forEach(([t, v], i) => (i ? ctx.lineTo(X(t), Y(v)) : ctx.moveTo(X(t), Y(v))));
      ctx.stroke();
    };
    line(shrinkPts, 'rgba(255,255,255,0.5)', 1.5);
    line(curve(0.5, 0.72), accent, 2);
    ctx.fillStyle = '#ffffff';
    for (const [t, v] of grow.pts) {
      if (t > 1.2) break;
      ctx.beginPath();
      ctx.arc(X(t), Y(v), hz > 200 ? 1.1 : 1.5, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.fillStyle = accent;
    ctx.fillText('growing, 0.50 s / 0.72', X(0.5), Y(1.08));
    ctx.fillStyle = 'rgba(255,255,255,0.6)';
    ctx.fillText('tucking in, 0.40 s / 0.88', X(0.62), Y(0.8));

    const overshoot = ((grow.peak - 1) * 100).toFixed(1);
    const frames = Math.round(grow.settle * hz);
    readout.textContent = `${hz} Hz: ${frames} frames, settled at ${grow.settle.toFixed(2)} s, ${overshoot}% overshoot.`;
    canvas.setAttribute(
      'aria-label',
      `Height spring from the resting pill to the open launcher over 1.2 seconds. Growing overshoots by ${overshoot}% and settles at ${grow.settle.toFixed(
        2
      )} s; tucking in settles without visible overshoot. Dots are frame samples at ${hz} Hz and lie on the same curve.`
    );
  }
  $$('.hz button').forEach((b) =>
    b.addEventListener('click', () => {
      hz = Number(b.dataset.hz);
      $$('.hz button').forEach((o) => o.setAttribute('aria-checked', o === b ? 'true' : 'false'));
      drawGraph();
    })
  );

  /* --------------------------------------------------------- lighter chart */

  {
    const chart = $('#weigh-chart');
    const views = $$('.weigh-view button');
    views.forEach((b) =>
      b.addEventListener('click', () => {
        chart.dataset.view = b.dataset.view;
        views.forEach((o) => o.setAttribute('aria-checked', o === b ? 'true' : 'false'));
      })
    );
  }
  document.fonts.ready.then(() => {
    islands.forEach((i) => i.remeasure());
    drawGraph();
  });

  /* ---------------------------------------------------------- tagline reveal */

  {
    const p = $('#tagline');
    const words = p.textContent.trim().split(/\s+/);
    p.textContent = '';
    words.forEach((w, i) => {
      const span = document.createElement('span');
      span.className = 'w';
      span.textContent = w;
      p.append(span, i < words.length - 1 ? ' ' : '');
    });
    const spans = $$('.w', p);
    if (reduced()) spans.forEach((s) => s.classList.add('on'));
    else {
      // Words light up in reading order as they cross 60% of the viewport.
      const io = new IntersectionObserver(
        (entries) => {
          const fresh = entries.filter((e) => e.isIntersecting).map((e) => e.target);
          fresh.sort((a, b) => spans.indexOf(a) - spans.indexOf(b));
          fresh.forEach((s, i) => {
            s.style.transitionDelay = i * 70 + 'ms';
            s.classList.add('on');
            io.unobserve(s);
          });
        },
        { rootMargin: '0px 0px -40% 0px' }
      );
      spans.forEach((s) => io.observe(s));
    }
  }

  /* ------------------------------------------------------------------ resize */

  let resizeFrame = 0;
  window.addEventListener('resize', () => {
    cancelAnimationFrame(resizeFrame);
    resizeFrame = requestAnimationFrame(() => {
      stages.forEach((fit) => fit());
      top.refitScale();
    });
  });

  // Turning on reduced motion mid visit stops the tour; springs snap anyway.
  window.matchMedia('(prefers-reduced-motion: reduce)').addEventListener('change', (e) => {
    if (e.matches) setPlaying(false);
  });
})();
