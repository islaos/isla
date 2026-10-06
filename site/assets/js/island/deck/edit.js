// Edit mode: the pill becomes a row of chips to reorder and hide glances; Done applies (gestures SPEC 4.6).
(function () {
  'use strict';

  const { Views, Glances, h, glyph, rv } = window.Isla;
  const DP = window.IslaParts.deck;

  // One chip per glance: glyph and name, and an eye to hide it (Home
  // cannot be hidden or moved).
  function chip(item) {
    const g = Glances[item.kind];
    const inner = h('span', 'dk-chip-in', [glyph(g.icon, 'dk-chip-ico'), h('b', null, g.label)]);
    const el = h('div', 'dk-chip' + (item.hidden ? ' is-hidden' : ''), inner);
    el.dataset.kind = item.kind;
    el.tabIndex = 0;
    el.setAttribute('role', 'listitem');
    el.setAttribute('aria-label', g.label + (item.kind === 'home' ? '' : ', arrows move it, H hides it'));
    if (item.kind !== 'home') {
      const eye = h('button', 'dk-eye', glyph(item.hidden ? 'eye_off' : 'eye'));
      eye.type = 'button';
      eye.tabIndex = -1;
      inner.append(eye);
      el.eye = eye;
    }
    return el;
  }

  Views.deck_edit = (d) => {
    const list = h('div', 'dk-chips', d.items.map(chip));
    list.setAttribute('role', 'list');
    list.setAttribute('aria-label', 'Glances in order');
    const done = h('button', 'dk-done', [glyph('check'), 'Done']);
    done.type = 'button';
    const el = h('div', 'i-view-inner', rv(h('div', 'dk-edit-row', [list, done]), 80, '0.94'));
    return { el, w: 'fit', h: 56, radius: 26, list, done };
  };

  // Moves `node` with `fn` and slides it from where it was (FLIP, 220 ms).
  function flip(node, fn) {
    const before = node.offsetLeft;
    fn();
    node.style.transition = 'none';
    node.style.transform = `translateX(${before - node.offsetLeft}px)`;
    void node.offsetWidth;
    node.style.transition = '';
    node.style.transform = '';
  }

  class Edit {
    constructor(deck) {
      this.deck = deck;
      this.on = false;
    }

    enter(how) {
      const deck = this.deck;
      deck.menu.close();
      deck.bubbles.closeCard();
      const out = deck.bubbles.kinds();
      const items = deck.order.filter((k) => !out.includes(k)).map((kind) => ({ kind, hidden: deck.hidden.has(kind) }));
      const view = deck.island.define('deck_edit', { items });
      view.done.addEventListener('click', (e) => {
        e.stopPropagation();
        this.apply();
      });
      Array.from(view.list.children).forEach((c) => this.bind(c));
      this.view = view;
      this.on = true;
      deck.openKind = null;
      deck.island.show('deck_edit');
      deck.pager.hideDots();
      deck.stopIdle();
      deck.bubbles.kick();
      deck.say('Edit glances: drag a glance to reorder it, the eye hides it, Done applies');
      if (how !== 'hold') view.list.firstElementChild.focus();
    }

    // Applies the order and the hidden set the chips show.
    apply() {
      if (!this.on) return;
      this.on = false;
      const chips = Array.from(this.view.list.children);
      const order = chips.map((c) => c.dataset.kind);
      const hidden = chips.filter((c) => c.classList.contains('is-hidden')).map((c) => c.dataset.kind);
      const focused = this.view.el.contains(document.activeElement);
      this.deck.setOrder(order, hidden);
      if (focused) this.deck.island.root.focus();
      this.deck.say('Glances saved: ' + order.filter((k) => !hidden.includes(k)).map((k) => Glances[k].label).join(', '));
    }

    toggleHidden(c) {
      if (!c.eye) return;
      const off = c.classList.toggle('is-hidden');
      c.eye.firstChild.textContent = window.Isla.G[off ? 'eye_off' : 'eye'];
      this.deck.say(Glances[c.dataset.kind].label + (off ? ' hidden' : ' shown'));
    }

    // One step left or right; Home keeps the first place. The neighbour
    // is what moves in the DOM, so the dragged chip keeps its pointer
    // capture and focus.
    shift(c, dir) {
      const other = dir < 0 ? c.previousElementSibling : c.nextElementSibling;
      if (!other || other.dataset.kind === 'home' || c.dataset.kind === 'home') return false;
      flip(other, () => (dir < 0 ? c.after(other) : c.before(other)));
      return true;
    }

    bind(c) {
      if (c.eye) {
        c.eye.addEventListener('click', (e) => {
          e.stopPropagation();
          this.toggleHidden(c);
        });
      }
      c.addEventListener('keydown', (e) => this.key(c, e));
      if (c.dataset.kind !== 'home') c.addEventListener('pointerdown', (e) => this.drag(c, e));
    }

    key(c, e) {
      const k = e.key;
      if (k === 'ArrowLeft' || k === 'ArrowRight') {
        flip(c, () => this.shift(c, k === 'ArrowLeft' ? -1 : 1));
        c.focus();
      } else if (k === 'h' || k === 'H' || k === ' ') this.toggleHidden(c);
      else if (k === 'Enter' || k === 'Escape') this.apply();
      else return;
      e.preventDefault();
      e.stopPropagation();
    }

    // The chip follows the pointer; neighbours slide aside when its centre
    // crosses theirs.
    drag(c, e) {
      if (e.button !== 0 || e.target.closest('.dk-eye')) return;
      e.stopPropagation();
      c.setPointerCapture(e.pointerId);
      const scale = this.deck.island.s.value || 1;
      const x0 = e.clientX, left0 = c.offsetLeft;
      c.classList.add('is-lifted');
      const move = (ev) => {
        const tx = (ev.clientX - x0) / scale + left0 - c.offsetLeft;
        c.style.transform = `translateX(${tx}px)`;
        const mid = c.offsetLeft + tx + c.offsetWidth / 2;
        const prev = c.previousElementSibling, next = c.nextElementSibling;
        if (next && mid > next.offsetLeft + next.offsetWidth / 2) this.shift(c, 1) && move(ev);
        else if (prev && mid < prev.offsetLeft + prev.offsetWidth / 2) this.shift(c, -1) && move(ev);
      };
      const up = () => {
        c.removeEventListener('pointermove', move);
        c.removeEventListener('pointerup', up);
        c.removeEventListener('pointercancel', up);
        c.classList.remove('is-lifted');
        c.style.transform = '';
      };
      c.addEventListener('pointermove', move);
      c.addEventListener('pointerup', up);
      c.addEventListener('pointercancel', up);
    }
  }

  DP.Edit = Edit;
})();
