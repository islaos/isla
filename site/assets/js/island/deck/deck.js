// The deck: the pill's glance carousel over Isla.Glances, with cards, quick actions, edit mode, bubbles and the idle return (gestures SPEC 2, 3).
(function () {
  'use strict';

  const { Glances, Views, h } = window.Isla;
  const DP = window.IslaParts.deck;
  const { T, measurePage } = DP;
  const KINDS = ['home', 'calendar', 'timer', 'media', 'lyrics', 'weather'];

  class Deck {
    // opts: { kinds, data (the shared sample object), say(text), panel()
    // (data for the Home panel), maxBubbles(), onInput() }.
    constructor(island, opts) {
      this.island = island;
      this.opts = Object.assign({ kinds: KINDS, data: {}, maxBubbles: () => 2 }, opts);
      this.data = this.opts.data;
      this.order = this.opts.kinds.filter((k) => Glances[k]);
      this.hidden = new Set();
      this.cache = {};
      this.openKind = null;
      this.stage = island.host.closest('.stage') || document.body;
      this.pager = new DP.Pager(island, (p) => this.settled(p));
      this.bubbles = new DP.Bubbles(this);
      this.menu = new DP.Menu(this);
      this.edit = new DP.Edit(this);
      this.pager.onPaint = () => this.bubbles.kick();
      this.data.changed = (kind, said) => {
        this.refreshAll();
        if (said) this.say(said);
      };
      this.data.onClose = () => this.closeCard();
      this.bindRoot();
      DP.bindPill(this);
      this.compose();
      island.show('deck');
      this.pager.paint();
      document.fonts.ready.then(() => this.remeasure());
    }

    say(text) {
      if (this.opts.say) this.opts.say(text);
    }
    indexOf(kind) {
      return this.pager.pages.findIndex((p) => p.kind === kind);
    }

    bindRoot() {
      const root = this.island.root;
      root.classList.add('dk-isla');
      root.tabIndex = 0;
      root.setAttribute('role', 'group');
      root.setAttribute('aria-label', 'Island. Arrows switch glances, Enter opens, Shift+F10 shows quick actions');
      const host = this.island.host;
      host.addEventListener('pointerenter', () => {
        this.hover = true;
        this.stopIdle();
      });
      host.addEventListener('pointerleave', () => {
        this.hover = false;
        this.armIdle();
      });
      document.addEventListener('pointerdown', (e) => this.outside(e), true);
      document.addEventListener('keydown', (e) => this.escape(e), true);
    }

    // ------------------------------------------------------------ pages

    pageFor(kind) {
      let p = this.cache[kind];
      if (!p) {
        p = { kind, g: Glances[kind], page: h('div', 'dk-page'), dot: h('i', 'dk-dot') };
        this.cache[kind] = p;
        this.build(p);
      }
      return p;
    }

    build(p) {
      p.view = Views[p.g.row](this.data);
      p.view.onResize = () => {
        measurePage(p);
        this.pager.paint();
      };
      p.page.replaceChildren(p.view.el);
      if (p.page.isConnected) measurePage(p);
    }

    // Rebuilds the carousel from the order, leaving out hidden glances and
    // bubbles; keeps the glance on screen if it is still there, else Home.
    compose() {
      const out = this.bubbles.kinds();
      const kinds = this.order.filter((k) => k === 'home' || (!this.hidden.has(k) && !out.includes(k)));
      const pages = kinds.map((k) => this.pageFor(k));
      const cur = this.pager.current;
      this.pager.setPages(pages, pages.includes(cur) ? cur : this.cache.home);
    }

    refresh(kind) {
      const p = this.cache[kind];
      if (p) {
        if (p.view.update) p.view.update(this.data);
        else this.build(p);
        if (p.page.isConnected) measurePage(p);
      }
      const g = Glances[kind];
      const card = g && g.card && this.island.current === g.card ? this.island.views[g.card] : null;
      if (card && card.update) card.update(this.data);
      this.bubbles.refresh(kind);
      this.pager.paint();
    }

    refreshAll() {
      this.order.forEach((k) => this.refresh(k));
    }

    remeasure() {
      this.pager.pages.forEach(measurePage);
      this.bubbles.list.forEach((b) => this.bubbles.remeasure(b));
      this.pager.paint();
    }

    settled(p) {
      this.say(p.g.label + ', ' + (this.pager.index + 1) + ' of ' + this.pager.n);
      this.armIdle();
    }

    // ------------------------------------------------------------ moves

    step(dir) {
      if (this.island.current !== 'deck') return;
      this.menu.close();
      this.pager.step(dir);
    }
    // The next glance, back to the first after the last.
    next() {
      if (this.island.current !== 'deck') this.closeAll();
      if (this.pager.index >= this.pager.n - 1) this.pager.jump(0);
      else this.step(1);
    }
    home() {
      this.closeAll();
      this.pager.jump(this.indexOf('home'));
    }

    activate() {
      if (this.island.current === 'deck') this.open(this.pager.aimed.kind);
    }

    // Opens a glance's card, the panel for Home; a bubbled glance grows its
    // bubble instead.
    open(kind) {
      const g = Glances[kind];
      const b = this.bubbles.find(kind);
      this.menu.close();
      if (b) return this.bubbles.openCard(b);
      this.bubbles.closeCard();
      if (this.edit.on || (kind !== 'home' && !g.card)) return;
      const name = kind === 'home' ? 'panel' : g.card;
      if (kind === 'home') this.island.define('panel', Object.assign({ view: 'expanded' }, this.opts.panel && this.opts.panel()));
      else this.island.define(name, this.data);
      this.island.show(name);
      this.openKind = kind;
      this.pager.hideDots();
      this.stopIdle();
      this.bubbles.kick();
      this.say(kind === 'home' ? 'Panel open' : g.label + ', open');
    }

    closeCard() {
      if (this.bubbles.card) return this.bubbles.closeCard();
      if (!this.openKind) return;
      const g = Glances[this.openKind];
      const focused = this.island.body.contains(document.activeElement);
      this.openKind = null;
      this.showDeck();
      if (focused) this.island.root.focus();
      this.say('Closed, ' + (g.card ? g.label : 'panel'));
    }

    // Back to the carousel on the shrinking pairs, the same glance.
    showDeck() {
      const isl = this.island;
      const s = this.pager.shapeAt(this.pager.index);
      const v = this.pager.view;
      Object.assign(v, { w: s.w, h: s.h, radius: s.r });
      isl.measure(v);
      isl.show('deck');
      Object.assign(isl.w, { response: 0.38, damping: 0.86 });
      Object.assign(isl.h, { response: 0.4, damping: 0.88 });
      this.pager.follow();
      this.bubbles.kick();
      this.armIdle();
    }

    closeAll() {
      this.menu.close(true);
      this.edit.apply();
      this.closeCard();
    }

    enterEdit(how) {
      this.closeCard();
      this.edit.enter(how);
    }

    // Done in edit mode: the new order (bubbles keep their old place).
    setOrder(order, hidden) {
      const next = order.slice();
      this.order.forEach((k, i) => {
        if (!next.includes(k)) next.splice(Math.min(i, next.length), 0, k);
      });
      this.order = next;
      this.hidden = new Set(hidden);
      this.compose();
      this.showDeck();
    }

    // The glance on screen pops out, or the first one that can.
    popOut() {
      const cur = this.pager.current.kind;
      const kind = this.bubbles.canBubble(cur) ? cur : this.pager.pages.map((p) => p.kind).find((k) => this.bubbles.canBubble(k));
      this.closeAll();
      if (kind) this.bubbles.detach(kind);
      else this.say('No glance on the pill can pop out');
    }

    // ------------------------------------------------- idle and outside

    interact() {
      this.stopIdle();
      if (this.opts.onInput) this.opts.onInput();
    }
    stopIdle() {
      clearTimeout(this.idleTimer);
    }
    // 8 s with no input, nothing open and a static glance on screen: rest.
    armIdle() {
      this.stopIdle();
      if (!this.idleOk()) return;
      this.idleTimer = setTimeout(() => {
        if (!this.idleOk()) return;
        this.pager.jump(this.indexOf('home'));
        this.say('Rest');
      }, T.idle);
    }
    idleOk() {
      const cur = this.pager.current;
      if (!cur || cur.kind === 'home' || this.hover || this.pressing || this.openKind) return false;
      if (this.bubbles.card || this.menu.open || this.edit.on) return false;
      return !(cur.g.live && cur.g.live(this.data));
    }

    // A press outside what is open closes it; on the pill that press does
    // nothing else. Controls marked data-deck-keep act on their own.
    outside(e) {
      const t = e.target;
      this.eat = false;
      this.engaged = this.stage.contains(t);
      if (!(t instanceof Element) || t.closest('[data-deck-keep]')) return;
      const inIsland = this.island.root.contains(t);
      const onPill = inIsland || this.bubbles.layer.contains(t);
      if (this.menu.open && !this.menu.el.contains(t)) {
        this.menu.close();
        this.eat = onPill;
      }
      const card = this.bubbles.card;
      if (card && !card.el.contains(t)) {
        this.bubbles.closeCard();
        this.eat = this.eat || inIsland;
      }
      if (this.openKind && !inIsland) this.closeCard();
      if (this.edit.on && !inIsland) this.edit.apply();
    }

    escape(e) {
      if (e.key !== 'Escape' || !(this.engaged || this.stage.contains(document.activeElement))) return;
      const card = this.bubbles.card;
      if (this.menu.open) this.menu.close(true);
      else if (this.edit.on) this.edit.apply();
      else if (card) {
        this.bubbles.closeCard();
        if (card.el.contains(document.activeElement)) card.el.focus();
      } else if (this.openKind) this.closeCard();
      else return;
      e.preventDefault();
      e.stopPropagation();
    }
  }

  window.Isla.Deck = Deck;
})();
