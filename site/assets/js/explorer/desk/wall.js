// The desk's wallpaper: the drawn images, or a built-in shader through IslaWall.mount, light or dark with the desk, paused for the shell's reasons.
(function () {
  'use strict';

  const { h, reduced, onMotionChange } = window.Isla;
  const X = window.IslaExplorer;
  const desk = X.desk;
  const wallEl = desk.el.querySelector('.ex-wall');

  // The drawn stand-ins for image wallpapers ('' is the night sky).
  const IMAGES = [
    { name: '', title: 'Night sky' },
    { name: 'dunes', title: 'Dunes' },
  ];
  const IW = () => window.IslaWall || null;
  const shaders = () => (IW() ? IW().list : []);
  const isShader = (name) => shaders().some((s) => s.name === name);

  // WallpaperActivity's reasons, the first that holds, with words.js's lines.
  const REASONS = [
    ['game', () => X.state.game, 'Paused: Game mode is on', 'Plays again when the game ends'],
    ['locked', () => X.state.locked, 'Paused: the screen is locked', 'Plays again after unlocking'],
    ['power-saver', () => X.state.profile === 'saver', 'Paused: Power saver', 'Balanced or Performance plays it'],
    ['reduced-motion', () => reduced(), 'Paused: Reduced motion is on', 'Island settings, Reduced motion'],
    ['paused', () => X.state.held, 'Paused', 'Play to start it again'],
    ['maximized', () => X.win.maximized(), 'Paused: a maximized window', 'Plays again when it is restored'],
  ];

  const W = { name: '', gl: null, offscreen: false };

  function reason() {
    if (!isShader(W.name)) return null;
    return REASONS.find((r) => r[1]()) || null;
  }

  // The CSS field when no GL player can run: the shader's own four colors.
  function cssField(name) {
    const colors = IW() && IW().colors ? IW().colors(name, X.state.dark) : null;
    if (colors) colors.forEach((c, i) => wallEl.style.setProperty('--c' + i, c));
    desk.el.dataset.shader = '';
  }

  function unmount() {
    if (!W.gl) return;
    W.gl.player.destroy();
    W.gl.canvas.remove();
    W.gl = null;
  }

  function mount(name) {
    if (W.gl) return W.gl.player.set(name);
    const canvas = h('canvas', 'ex-wall-gl');
    wallEl.append(canvas);
    try {
      W.gl = { canvas, player: IW().mount(canvas, { name, dark: X.state.dark, paused: !!reason() || W.offscreen }) };
    } catch (e) {
      canvas.remove();
      cssField(name);
    }
  }

  function sync() {
    const r = reason();
    const still = !!r || W.offscreen;
    desk.el.toggleAttribute('data-still', still);
    if (W.gl) {
      if (still) W.gl.player.pause(r ? r[0] : 'offscreen');
      else W.gl.player.play();
    }
    X.emit('wall', { name: W.name, reason: r });
  }

  function apply() {
    const shader = isShader(W.name);
    delete desk.el.dataset.shader;
    if (W.name) desk.el.dataset.wall = W.name;
    else delete desk.el.dataset.wall;
    if (shader && IW().mount) mount(W.name);
    else {
      unmount();
      if (shader) cssField(W.name);
    }
    sync();
  }

  X.wall = {
    images: IMAGES,
    shaders,
    isShader,
    reason,
    get name() {
      return W.name;
    },
    set(name) {
      const known = IMAGES.some((i) => i.name === name) || isShader(name);
      if (!known) return X.say('That wallpaper is not on this desk.');
      W.name = name;
      apply();
    },
    title(name) {
      const s = shaders().find((x) => x.name === name);
      return s ? s.title : (IMAGES.find((i) => i.name === name) || IMAGES[0]).title;
    },
    // The page scrolled the desk away: nobody sees it, so it holds still.
    offscreen(off) {
      W.offscreen = off;
      sync();
    },
  };

  X.on('state', ({ key }) => {
    if (key === 'dark') {
      if (W.gl) W.gl.player.setDark(X.state.dark);
      else if (isShader(W.name)) cssField(W.name);
    }
    if (['game', 'locked', 'profile', 'held'].includes(key)) sync();
  });
  X.on('windows', sync);
  onMotionChange(sync);
  apply();
})();
