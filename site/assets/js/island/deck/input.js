// Pointer, wheel and keys on the deck's pill: drag and wheel page, click opens, right click, long press and the pull down (gestures SPEC 4.1, 4.2).
(function () {
  'use strict';

  const DP = window.IslaParts.deck;
  const { T, clamp, banded } = DP;

  const axisOf = (dx, dy) => (Math.abs(dx) > Math.abs(dy) * T.axisBias ? 'x' : dy > 0 ? 'down' : 'up');

  // Pointer velocity in px/ms over the last samples; zero after a rest.
  function velocity(samples, now) {
    if (samples.length < 2) return 0;
    const a = samples[0], b = samples[samples.length - 1];
    if (now - b[0] >= 80 || b[0] - a[0] <= 0) return 0;
    return (b[1] - a[1]) / (b[0] - a[0]);
  }

  // The release projects the velocity 0.18 s ahead, at most one glance
  // from where the drag started, and hands the spring its velocity.
  function release(pos, start, vx) {
    const v = (-vx * 1000) / T.dragDistance;
    const base = Math.round(start);
    return {
      index: clamp(Math.round(pos + v * T.flick), base - 1, base + 1),
      velocity: clamp(v, -T.velocityCap, T.velocityCap),
    };
  }

  function bindPill(deck) {
    const isl = deck.island;
    const body = isl.body;
    const pager = deck.pager;
    let press = null;
    const scale = () => isl.s.value || 1;

    function down(e) {
      if (deck.eat) {
        deck.eat = false;
        return;
      }
      if (e.button === 1 && isl.current === 'deck') {
        e.preventDefault();
        return deck.home('middle');
      }
      if (e.button !== 0) return;
      deck.interact();
      if (deck.openKind) {
        press = { card: true, x: e.clientX, y: e.clientY };
        return;
      }
      if (isl.current !== 'deck') return;
      press = { x: e.clientX, y: e.clientY, pos0: pager.pos.value, axis: null, samples: [], long: false, bud: null };
      deck.pressing = true;
      body.setPointerCapture(e.pointerId);
      press.timer = setTimeout(() => {
        if (!press || press.axis) return;
        press.long = true;
        deck.enterEdit('hold');
      }, T.longPress);
    }

    function startAxis(dx, dy) {
      press.axis = axisOf(dx, dy);
      clearTimeout(press.timer);
      if (press.axis === 'down') {
        press.bud = deck.bubbles.pullStart(pager.aimed.kind);
        if (!press.bud) press.axis = 'none';
      }
    }

    function move(e) {
      if (!press) return;
      const dx = (e.clientX - press.x) / scale(), dy = (e.clientY - press.y) / scale();
      if (press.card) {
        if (dy < -T.pushClose) {
          press = null;
          deck.closeCard('push');
        }
        return;
      }
      if (press.long) return;
      if (!press.axis) {
        if (Math.hypot(dx, dy) < T.slop) return;
        startAxis(dx, dy);
      }
      if (press.axis === 'x') {
        const now = performance.now();
        press.samples.push([now, dx]);
        while (press.samples.length > 2 && now - press.samples[0][0] > 100) press.samples.shift();
        pager.drag(press.pos0 - dx / T.dragDistance);
      } else if (press.axis === 'down') deck.bubbles.budPose(press.bud, dx, dy);
    }

    function up(e, cancel) {
      if (!press) return;
      const p = press;
      press = null;
      deck.pressing = false;
      clearTimeout(p.timer);
      if (p.card || p.long) return;
      const dy = (e.clientY - p.y) / scale();
      if (p.axis === 'x') {
        const r = release(pager.pos.value, p.pos0, cancel ? 0 : velocity(p.samples, performance.now()));
        pager.go(r.index, r.velocity);
      } else if (p.axis === 'down') deck.bubbles.pullEnd(p.bud, cancel ? 0 : dy);
      else if (!p.axis && !cancel) deck.activate('click');
      deck.armIdle();
    }

    body.addEventListener('pointerdown', down);
    body.addEventListener('pointermove', move);
    body.addEventListener('pointerup', (e) => up(e, false));
    body.addEventListener('pointercancel', (e) => up(e, true));
    body.addEventListener('contextmenu', (e) => {
      e.preventDefault();
      if (press) up(e, true);
      if (isl.current === 'deck' || deck.openKind) deck.menu.toggle(deck.openKind || pager.aimed.kind, null, false);
    });
    bindWheel(deck);
    bindKeys(deck);
  }

  // A mouse notch steps one glance then locks 140 ms; a touchpad stream
  // scrubs like a drag and settles 150 ms after its last delta.
  function bindWheel(deck) {
    const pager = deck.pager;
    let lockUntil = 0;
    let scrub = null;
    deck.island.root.addEventListener(
      'wheel',
      (e) => {
        if (deck.island.current !== 'deck') return;
        e.preventDefault();
        deck.interact();
        deck.menu.close();
        const d = Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : e.deltaY;
        if (e.deltaMode !== 0 || Math.abs(d) >= T.notch) {
          const now = performance.now();
          if (now < lockUntil) return;
          lockUntil = now + T.wheelLock;
          pager.step(Math.sign(d));
          return deck.armIdle();
        }
        if (!scrub) scrub = { start: Math.round(pager.pos.target), acc: 0 };
        scrub.acc += d;
        pager.drag(banded(scrub.start + scrub.acc / T.dragDistance, pager.n));
        clearTimeout(scrub.timer);
        scrub.timer = setTimeout(() => {
          pager.go(clamp(Math.round(pager.pos.value), scrub.start - 1, scrub.start + 1));
          scrub = null;
          deck.armIdle();
        }, T.wheelSettle);
      },
      { passive: false }
    );
  }

  // Keys on the focused island: arrows or [ ] switch, Enter opens, Home
  // rests, Shift+F10 or the Menu key open the quick actions.
  function bindKeys(deck) {
    const root = deck.island.root;
    const keys = {
      ArrowLeft: () => deck.step(-1),
      '[': () => deck.step(-1),
      ArrowRight: () => deck.step(1),
      ']': () => deck.step(1),
      Enter: () => deck.activate('key'),
      ' ': () => deck.activate('key'),
      Home: () => deck.home('key'),
      ContextMenu: () => deck.menu.toggle(deck.pager.aimed.kind, null, true),
    };
    root.addEventListener('keydown', (e) => {
      if (e.target !== root || deck.island.current !== 'deck') return;
      const name = e.key === 'F10' && e.shiftKey ? 'ContextMenu' : e.key;
      if (!keys[name]) return;
      e.preventDefault();
      deck.interact();
      keys[name]();
    });
  }

  DP.bindPill = bindPill;
})();
