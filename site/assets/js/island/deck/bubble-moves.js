// How a bubble leaves and rejoins the pill: the pull down with its neck, the bud from the side, the fly to its slot and the merge back.
(function () {
  'use strict';

  const DP = window.IslaParts.deck;
  const { clamp, B, SIDE } = DP;

  Object.assign(DP.Bubbles.prototype, {
    // The glance leaves the carousel; the pill crossfades to Home if it
    // was showing it.
    leavePill(kind) {
      const deck = this.deck;
      const leaving = deck.pager.current && deck.pager.current.kind === kind;
      deck.compose();
      if (leaving) deck.pager.jump(deck.indexOf('home'), 260);
    },

    // Sends a budding bubble to its slot; the neck thins and snaps on the way.
    fly(b) {
      b.mode = 'fly';
      b.x.set(this.slotX(b));
      b.y.set(0);
      b.s.set(1);
      b.ink.set(1);
      b.tether.set(0);
      this.leavePill(b.kind);
      this.deck.say(b.g.label + ' popped out as a bubble ' + SIDE[b.side]);
      this.kick();
    },

    // From the menu or a key: it buds from the pill's side edge.
    detach(kind) {
      const why = this.refuse(kind);
      if (why) {
        this.deck.say(why);
        return null;
      }
      const b = this.make(kind, this.freeSide());
      const P = this.pillRect();
      this.snap(b, { x: b.side === 'r' ? P.r - b.w - 6 : P.l + 6, y: 0, s: 0.8, ink: 0, tether: 1, vis: 1 });
      this.fly(b);
      return b;
    },

    // The pull: a drag down on a glance that can bubble.
    pullStart(kind) {
      const why = this.refuse(kind);
      if (why) {
        this.deck.say(why);
        return null;
      }
      const b = this.make(kind, this.freeSide());
      b.mode = 'bud';
      this.budPose(b, 0, 0);
      return b;
    },

    // The bud grows under the pill as it is pulled; the neck breaks at
    // about 28 px of gap, and 36 px detaches on release.
    budPose(b, dx, dy) {
      if (!b) return;
      const gap = dy <= B.pinAt ? -32 + dy * 1.2 : 11.2 + 34 * (1 - Math.exp(-(dy - B.pinAt) / 40));
      const P = this.pillRect();
      const k = clamp(dy / B.pinAt, 0, 1);
      this.snap(b, {
        x: clamp(dx * 0.35, -40, 40) - b.w / 2,
        y: P.b + gap,
        s: 0.7 + 0.3 * k,
        ink: clamp((gap + 14) / 20, 0, 1),
        tether: clamp(1 - Math.max(0, gap) / 32, 0, 1),
        vis: 1,
      });
      this.kick();
    },

    pullEnd(b, dy) {
      if (!b) return;
      if (dy >= B.pinAt) this.fly(b);
      else this.retract(b);
    },

    retract(b) {
      b.mode = 'retract';
      b.x.set(-b.w / 2);
      b.y.set(0);
      b.s.set(0.6);
      b.ink.set(0);
      b.tether.set(1);
      this.kick();
    },

    // Dragged onto the pill (or Delete): it sinks back in and the pill
    // shows that glance again, at its place in the order.
    merge(b) {
      if (this.card === b) this.closeCard();
      b.mode = 'merge';
      b.x.set(-b.w / 2);
      b.y.set(0);
      b.s.set(0.55);
      b.ink.set(0);
      b.tether.set(1);
      const deck = this.deck;
      deck.compose();
      const i = deck.indexOf(b.kind);
      if (i >= 0 && !this.isOpen()) deck.pager.jump(i, 260);
      deck.say(b.g.label + ' returned to the island');
      this.kick();
    },

    // A dragged bubble: merges when its gap to the pill is 3 px or less,
    // else springs back to its slot.
    drop(b) {
      const P = this.pillRect();
      const rect = { l: b.x.value, r: b.x.value + b.w, t: b.y.value, b: b.y.value + 32 };
      if (DP.gapOf(P, rect) <= B.mergeGap) return this.merge(b);
      b.mode = 'fly';
      b.y.set(0);
      this.kick();
    },
  });
})();
