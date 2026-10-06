// Quick actions: the card under the pill or a bubble with a glance's actions, joined by a concave neck (gestures SPEC 4.4).
(function () {
  'use strict';

  const { Glances, h, glyph, rv } = window.Isla;
  const DP = window.IslaParts.deck;

  class Menu {
    constructor(deck) {
      this.deck = deck;
      this.open = false;
      this.el = h('div', 'dk-qa');
      this.card = h('div', 'dk-qa-card');
      this.card.setAttribute('role', 'menu');
      this.el.append(h('span', 'dk-qa-neck'), this.card);
      this.card.addEventListener('keydown', (e) => this.key(e));
      this.el.addEventListener('pointerdown', (e) => e.stopPropagation());
    }

    toggle(kind, bubble, focus) {
      if (this.open && this.kind === kind && this.bubble === bubble) return this.close(true);
      this.show(kind, bubble, focus);
    }

    show(kind, bubble, focus) {
      const g = Glances[kind];
      if (!g) return;
      this.kind = kind;
      this.bubble = bubble || null;
      this.open = true;
      this.deck.pager.hideDots();
      this.deck.stopIdle();
      this.el.classList.remove('is-shown');
      this.el.classList.toggle('is-bubble', !!bubble);
      (bubble ? bubble.el : this.deck.island.root).append(this.el);
      this.build(0, focus);
      void this.el.offsetWidth;
      this.el.classList.add('is-shown');
      this.deck.say(g.label + ' quick actions');
    }

    close(refocus) {
      if (!this.open) return;
      this.open = false;
      this.el.classList.remove('is-shown');
      const host = this.bubble ? this.bubble.el : this.deck.island.root;
      setTimeout(() => !this.open && this.el.remove(), 200);
      if (refocus && this.el.contains(document.activeElement)) host.focus();
      this.deck.armIdle();
    }

    // The deck adds "Pop out as bubble" to a glance that can bubble, and
    // "Return to island" to a bubble.
    rows() {
      const deck = this.deck;
      const g = Glances[this.kind];
      const list = g.actions(deck.data).slice();
      const b = this.bubble;
      if (b) list.push({ icon: 'up', label: 'Return to island', hint: 'Delete', run: () => deck.bubbles.merge(b) });
      else if (deck.bubbles.canBubble(this.kind) && !deck.openKind) {
        list.push({ icon: 'pin', label: 'Pop out as bubble', hint: 'drag \u2193', run: () => deck.bubbles.detach(this.kind) });
      }
      return list;
    }

    head() {
      const g = Glances[this.kind];
      const o = g.head ? g.head(this.deck.data) : { icon: g.icon, text: g.label };
      return h('div', 'dk-qa-head', [glyph(o.icon), o.text, o.bold ? h('b', null, o.bold) : null, o.tail || null]);
    }

    build(focusIndex, focus) {
      this.list = this.rows();
      const buttons = this.list.map((a, i) => {
        const b = h('button', 'dk-qa-row' + (a.on ? ' is-on' : ''), [glyph(a.icon), h('span', null, a.label), a.hint ? h('span', 'dk-qa-hint', a.hint) : null]);
        b.type = 'button';
        b.setAttribute('role', 'menuitem');
        b.tabIndex = -1;
        b.addEventListener('click', (e) => {
          e.stopPropagation();
          this.run(i);
        });
        return rv(b, 40 + i * 25, '0.97');
      });
      this.buttons = buttons;
      this.card.replaceChildren(rv(this.head(), 20, '0.97'), ...buttons);
      if (focus && buttons[focusIndex]) buttons[focusIndex].focus();
    }

    run(i) {
      const a = this.list[i];
      if (!a) return;
      const refocus = this.card.contains(document.activeElement);
      if (!a.keep) this.close(refocus);
      const said = a.run(this.deck);
      this.deck.refreshAll();
      this.deck.say(typeof said === 'string' ? said : a.label);
      if (!a.keep || !this.open) return;
      this.build(i, refocus);
      this.buttons[i].classList.add('is-hit');
      setTimeout(() => this.buttons[i] && this.buttons[i].classList.remove('is-hit'), 220);
    }

    key(e) {
      const i = this.buttons.indexOf(document.activeElement);
      const n = this.buttons.length;
      if (e.key === 'ArrowDown') this.buttons[(i + 1) % n].focus();
      else if (e.key === 'ArrowUp') this.buttons[(i - 1 + n) % n].focus();
      else if (e.key === 'Tab') return this.close(false);
      else return;
      e.preventDefault();
      e.stopPropagation();
    }
  }

  DP.Menu = Menu;
})();
