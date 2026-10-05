// The closed-form damped spring and the one frame loop every island animates with.
(function () {
  'use strict';

  const reducedQuery = window.matchMedia('(prefers-reduced-motion: reduce)');
  const reduced = () => reducedQuery.matches;

  // SwiftUI's spring(response:dampingFraction:), solved in closed form so the
  // curve is identical at any refresh rate. Mirrors components/Spring.qml.
  class Spring {
    constructor(value, response, damping, epsilon) {
      this.value = value;
      this.target = value;
      this.velocity = 0;
      this.response = response;
      this.damping = damping;
      this.epsilon = epsilon === undefined ? 0.04 : epsilon;
      this.moving = false;
    }

    set(target) {
      this.target = target;
      if (reduced()) {
        this.snap();
        return;
      }
      if (target !== this.value) this.moving = true;
    }

    snap() {
      this.value = this.target;
      this.velocity = 0;
      this.moving = false;
    }

    step(dt) {
      if (!this.moving) return;
      const d0 = this.value - this.target;
      const v0 = this.velocity;
      const w0 = (2 * Math.PI) / Math.max(this.response, 0.01);
      const z = this.damping;
      let d, v;
      if (z < 1) {
        const a = z * w0;
        const wd = w0 * Math.sqrt(1 - z * z);
        const b = (v0 + a * d0) / wd;
        const e = Math.exp(-a * dt);
        const c = Math.cos(wd * dt);
        const s = Math.sin(wd * dt);
        d = e * (d0 * c + b * s);
        v = e * ((b * wd - a * d0) * c - (a * b + d0 * wd) * s);
      } else {
        const k = v0 + w0 * d0;
        const e = Math.exp(-w0 * dt);
        d = (d0 + k * dt) * e;
        v = (k - w0 * (d0 + k * dt)) * e;
      }
      if (Math.abs(d) < this.epsilon && Math.abs(v) < this.epsilon * 20) {
        this.snap();
        return;
      }
      this.velocity = v;
      this.value = this.target + d;
    }
  }

  // One requestAnimationFrame loop for every island on the page. A stalled
  // frame (tab in background) must not fling a spring, so dt caps at 1/30 s.
  const Ticker = {
    jobs: new Set(),
    last: 0,
    running: false,
    add(job) {
      this.jobs.add(job);
      if (!this.running) {
        this.running = true;
        this.last = performance.now();
        requestAnimationFrame((t) => this.frame(t));
      }
    },
    frame(now) {
      const dt = Math.min((now - this.last) / 1000, 1 / 30);
      this.last = now;
      for (const job of Array.from(this.jobs)) {
        if (job(dt) === false) this.jobs.delete(job);
      }
      if (this.jobs.size) requestAnimationFrame((t) => this.frame(t));
      else this.running = false;
    },
  };

  Object.assign(window.Isla, { Spring, Ticker, reduced });
})();
