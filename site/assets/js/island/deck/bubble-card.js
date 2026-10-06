// A bubble grows in place into its glance's card (inner edge fixed) and shrinks back; pointer and keys on a bubble (gestures SPEC 2.3.1).
(function () {
  'use strict';

  const { Views, reduced } = window.Isla;
  const DP = window.IslaParts.deck;
  const { T } = DP;

  Object.assign(DP.Bubbles.prototype, {
    openCard(b) {
      if (b.mode !== 'park' || this.isOpen()) return;
      if (this.card && this.card !== b) this.closeCard();
      const deck = this.deck;
      deck.menu.close();
      const view = Views[b.g.card](deck.data);
      view.el.classList.add('dk-bcard-view');
      view.el.style.width = view.w + 'px';
      b.cardWrap.style.width = view.w + 'px';
      b.cardWrap.replaceChildren(view.el);
      const ch = view.h || Math.ceil(view.el.offsetHeight);
      b.view = view;
      b.mode = 'card';
      this.card = b;
      Object.assign(b.bw, { response: 0.44, damping: 0.74 });
      Object.assign(b.bh, { response: 0.5, damping: 0.72 });
      b.bw.set(view.w);
      b.bh.set(ch);
      b.br.set(view.radius || 34);
      b.el.classList.add('is-card');
      b.el.setAttribute('aria-expanded', 'true');
      void b.cardWrap.offsetWidth;
      b.cardWrap.classList.add('is-shown');
      deck.pager.hideDots();
      deck.stopIdle();
      deck.say(b.g.label + ', open in the bubble');
      this.kick();
    },

    closeCard() {
      const b = this.card;
      if (!b) return;
      this.card = null;
      b.mode = 'closing';
      b.cardWrap.classList.remove('is-shown');
      b.el.classList.remove('is-card');
      b.el.setAttribute('aria-expanded', 'false');
      Object.assign(b.bw, { response: 0.38, damping: 0.86 });
      Object.assign(b.bh, { response: 0.4, damping: 0.88 });
      b.bw.set(b.miniW);
      b.bh.set(32);
      b.br.set(16);
      this.deck.say(b.g.label + ', bubble');
      this.deck.armIdle();
      if (reduced()) this.parkCard(b);
      this.kick();
    },

    parkCard(b) {
      b.mode = 'park';
      b.cardWrap.replaceChildren();
      b.view = null;
      for (const k of ['bw', 'bh', 'br']) b[k].snap();
    },

    toggleCard(b) {
      if (b.mode === 'card') this.closeCard();
      else this.openCard(b);
    },
  });

  // Press, drag, click and keys on one bubble. A parked bubble drags (and
  // merges); an open card only takes a push up of 30 px to close.
  function bindBubble(deck, b) {
    const bubbles = () => deck.bubbles;
    let press = null;
    const scale = () => deck.island.s.value || 1;
    b.el.addEventListener('pointerdown', (e) => {
      if (deck.eat) {
        deck.eat = false;
        return;
      }
      if (e.button !== 0) return;
      deck.interact();
      press = { x: e.clientX, y: e.clientY, card: b.mode === 'card', x0: b.x.value, moved: false };
      if (!press.card && b.mode === 'park') b.el.setPointerCapture(e.pointerId);
    });
    b.el.addEventListener('pointermove', (e) => {
      if (!press) return;
      const dx = (e.clientX - press.x) / scale(), dy = (e.clientY - press.y) / scale();
      if (press.card) {
        if (dy < -T.pushClose) {
          press = null;
          bubbles().closeCard();
        }
        return;
      }
      if (!press.moved && Math.hypot(dx, dy) < T.slop) return;
      if (b.mode !== 'park' && b.mode !== 'drag') return;
      press.moved = true;
      b.mode = 'drag';
      b.el.classList.add('is-grabbing');
      bubbles().snap(b, { x: press.x0 + dx, y: Math.max(0, dy * 0.8) });
      bubbles().kick();
    });
    const end = (e, cancel) => {
      if (!press) return;
      const p = press;
      press = null;
      b.el.classList.remove('is-grabbing');
      if (p.card) return;
      if (p.moved) bubbles().drop(b);
      else if (!cancel) bubbles().toggleCard(b);
    };
    b.el.addEventListener('pointerup', (e) => end(e, false));
    b.el.addEventListener('pointercancel', (e) => end(e, true));
    b.el.addEventListener('contextmenu', (e) => {
      e.preventDefault();
      press = null;
      deck.menu.toggle(b.kind, b, false);
    });
    b.el.addEventListener('keydown', (e) => bubbleKey(deck, b, e));
  }

  function bubbleKey(deck, b, e) {
    if (e.target !== b.el) return;
    const menuKey = e.key === 'ContextMenu' || (e.key === 'F10' && e.shiftKey);
    if (e.key === 'Enter' || e.key === ' ') deck.bubbles.toggleCard(b);
    else if (e.key === 'Delete' || e.key === 'Backspace') deck.bubbles.merge(b);
    else if (menuKey) deck.menu.toggle(b.kind, b, true);
    else return;
    e.preventDefault();
    deck.interact();
  }

  DP.bindBubble = bindBubble;
})();
