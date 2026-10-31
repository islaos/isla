// IslaWall.mount: one shader wallpaper live on a canvas, stepped at 30 fps like the shell's default rate, paused off screen, still under reduced motion, crossfading picks and fading light and dark as the shell does.
(function () {
  'use strict';

  const Wall = window.IslaWall;
  const kit = Wall.kit;
  const Isla = window.Isla;

  // ShaderClock's default rate (Wallpaper.shaderRate 30), a little early
  // so 60 Hz lands on every second refresh.
  const STEP = 1 / 30 - 0.002;
  // NativeShader's light and dark color fade, WallpaperLayer's crossfade.
  const TONE_S = 0.36;
  const FADE_S = 0.6;
  // Device pixels: a ratio up to 1.5 and at most about a 2K screen's worth.
  const MAX_DPR = 1.5;
  const MAX_PIXELS = 2560 * 1440;

  const reduced = () => !!(Isla && Isla.reduced && Isla.reduced());
  const live = new Set();
  if (Isla && Isla.onMotionChange) Isla.onMotionChange(() => live.forEach((m) => m.wake()));

  const rgbs = new Map();
  // The colors of `name` at `tone` (0 light, 1 dark), as four [r, g, b].
  function tones(name, tone) {
    if (!rgbs.has(name)) rgbs.set(name, [false, true].map((d) => Wall.colors(name, d).map(kit.rgb)));
    const [light, dark] = rgbs.get(name);
    return light.map((l, i) => l.map((v, j) => v + (dark[i][j] - v) * tone));
  }

  class Mount {
    constructor(canvas, opts) {
      this.canvas = canvas;
      this.name = opts.name;
      this.dark = !!opts.dark;
      this.tone = this.dark ? 1 : 0;
      this.time = 0;
      this.acc = 0;
      this.fade = null;
      this.held = new Set(opts.paused ? ['paused'] : []);
      this.offscreen = false;
      this.ticking = false;
      this.css = [0, 0];
      this.gl = kit.context(canvas, false);
      this.job = (dt) => this.frame(dt);
      this.watch();
      this.live = true;
      live.add(this);
    }

    watch() {
      this.lost = (e) => e.preventDefault();
      this.restored = () => {
        delete this.gl.islaPrograms;
        kit.context(this.canvas, false);
        this.render();
      };
      this.canvas.addEventListener('webglcontextlost', this.lost);
      this.canvas.addEventListener('webglcontextrestored', this.restored);
      this.sizer = new ResizeObserver(() => this.resize());
      this.sizer.observe(this.canvas);
      this.seen = new IntersectionObserver((entries) => {
        this.offscreen = !entries[entries.length - 1].isIntersecting;
        this.wake();
      });
      this.seen.observe(this.canvas);
    }

    playing() {
      return !!this.gl && !this.held.size && !this.offscreen && !this.fade && !reduced();
    }

    animating() {
      return !!this.fade || this.tone !== (this.dark ? 1 : 0);
    }

    // Starts the frame loop when there is something to move.
    wake() {
      if (this.ticking || !this.live || !this.gl) return;
      if (!this.playing() && !this.animating()) return;
      this.ticking = true;
      Isla.Ticker.add(this.job);
    }

    // One refresh: steps the colors and the crossfade every refresh, the
    // clock every 30th of a second. False ends the loop.
    frame(dt) {
      if (!this.live) return (this.ticking = false);
      let dirty = this.stepTone(dt) | this.stepFade(dt);
      if (this.playing()) {
        this.acc += dt;
        if (this.acc >= STEP) {
          this.time += this.acc;
          this.acc = 0;
          dirty = true;
        }
      }
      if (dirty) this.render();
      if (this.playing() || this.animating()) return true;
      return (this.ticking = false);
    }

    stepTone(dt) {
      const goal = this.dark ? 1 : 0;
      if (this.tone === goal) return false;
      const step = dt / TONE_S;
      this.tone = Math.abs(goal - this.tone) <= step ? goal : this.tone + Math.sign(goal - this.tone) * step;
      return true;
    }

    stepFade(dt) {
      if (!this.fade) return false;
      this.fade.k = Math.min(1, this.fade.k + dt / FADE_S);
      if (this.fade.k >= 1) this.fade = null;
      return true;
    }

    resize() {
      const box = this.canvas.getBoundingClientRect();
      if (!box.width || !box.height) return;
      let dpr = Math.min(window.devicePixelRatio || 1, MAX_DPR);
      dpr = Math.min(dpr, Math.sqrt(MAX_PIXELS / (box.width * box.height)));
      this.css = [box.width, box.height];
      this.canvas.width = Math.max(1, Math.round(box.width * dpr));
      this.canvas.height = Math.max(1, Math.round(box.height * dpr));
      this.render();
    }

    render() {
      if (!this.live || !this.css[0]) return;
      if (!this.gl) return kit.gradient(this.canvas, this.name, this.dark);
      if (this.gl.isContextLost()) return;
      const f = this.fade;
      if (f) kit.draw(this.gl, f.name, f.time, tones(f.name, this.tone), this.css, 1);
      // WallpaperLayer's fade: OutCubic over the frozen old picture.
      const alpha = f ? 1 - Math.pow(1 - f.k, 3) : 1;
      kit.draw(this.gl, this.name, this.time, tones(this.name, this.tone), this.css, alpha);
    }

    pick(name) {
      if (!this.live || name === this.name) return;
      // Both stand still through the fade, the new one at time 0 (its poster).
      this.fade = reduced() || !this.gl ? null : { name: this.name, time: this.time, k: 0 };
      this.name = name;
      this.time = 0;
      this.acc = 0;
      this.render();
      this.wake();
    }

    setDark(dark) {
      if (!this.live) return;
      this.dark = !!dark;
      if (reduced() || !this.gl) this.tone = this.dark ? 1 : 0;
      this.render();
      this.wake();
    }

    // Holds the clock for `reason` until play(reason); play() lifts every hold.
    pause(reason) {
      this.held.add(reason || 'paused');
    }

    play(reason) {
      if (reason) this.held.delete(reason);
      else this.held.clear();
      this.wake();
    }

    destroy() {
      if (!this.live) return;
      this.live = false;
      live.delete(this);
      this.sizer.disconnect();
      this.seen.disconnect();
      this.canvas.removeEventListener('webglcontextlost', this.lost);
      this.canvas.removeEventListener('webglcontextrestored', this.restored);
      const lose = this.gl && this.gl.getExtension('WEBGL_lose_context');
      if (lose) lose.loseContext();
      this.gl = null;
    }
  }

  // The contract's handle: set(name), setDark(bool), pause(reason), play(), destroy().
  Wall.mount = function (canvas, opts) {
    const m = new Mount(canvas, opts || {});
    m.resize();
    m.wake();
    return {
      set: (name) => m.pick(name),
      setDark: (dark) => m.setDark(dark),
      pause: (reason) => m.pause(reason),
      play: (reason) => m.play(reason),
      destroy: () => m.destroy(),
    };
  };
})();
