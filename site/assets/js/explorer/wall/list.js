// window.IslaWall's list: the built-in shader wallpapers in shell/services/wallpaper/Shaders.qml's order, names, titles and colors, and the registry their sources fill.
(function () {
  'use strict';

  // Four colors each, preset for light and for dark (never the live palette).
  const list = [
    ['tide', 'Tide', ['#c9dcf1', '#f6f7fa', '#b4cfec', '#6c8cb0'], ['#0a1424', '#1b2541', '#21406a', '#5b7dac']],
    ['isobar', 'Isobar', ['#f5f7f6', '#e3ecea', '#c8dcd8', '#3f6f6b'], ['#0a1517', '#11252a', '#1d3e44', '#7fb3ae']],
    ['gale', 'Gale', ['#f5f5f2', '#e6e6df', '#d3d4ca', '#3c434b'], ['#0b1015', '#121a21', '#1d2a34', '#cfc8b6']],
    ['relief', 'Relief', ['#bccdb5', '#f8f9f6', '#c8d7c1', '#6a876c'], ['#0b1a13', '#9fb3a6', '#2f5240', '#c8dccb']],
    ['papercut', 'Papercut', ['#f6f5f2', '#c9c3ba', '#e4e0d9', '#38322c'], ['#0f1015', '#514e5c', '#262530', '#000000']],
    ['agate', 'Agate', ['#f8f6f3', '#ecdfd3', '#d8bca4', '#94573a'], ['#140f0c', '#231914', '#4a2f22', '#d29a74']],
    ['halftone', 'Halftone', ['#f6f7f3', '#a6bd9e', '#b3cbc6', '#56745a'], ['#0d130f', '#3b5642', '#2c4b48', '#93b38f']],
    ['reeded', 'Reeded', ['#f7f5f8', '#ddd6ec', '#f0c6d2', '#ffffff'], ['#110b17', '#3d2f66', '#a5587a', '#ead0dc']],
    ['range', 'Range', ['#f5f7f3', '#dde6dc', '#a9bea9', '#5f7a66'], ['#0c1816', '#5e8274', '#2c483e', '#060c0b']],
    ['dune', 'Dune', ['#eef2f6', '#f3e8da', '#e1c6a2', '#bf8c66'], ['#110f1a', '#6e4c4a', '#46302f', '#1a1317']],
    ['swell', 'Swell', ['#f4f7f6', '#d3e3e2', '#8fb2b4', '#fbfcfb'], ['#091317', '#1f474e', '#0b2128', '#8db5b1']],
    ['dusk', 'Dusk', ['#f6f3f6', '#ead9e1', '#d8a7b1', '#c46f69'], ['#110c19', '#3a2443', '#8a4c62', '#e3a283']],
    ['orbit', 'Orbit', ['#e9eff0', '#f8fafa', '#2f6d70', '#86a4a6'], ['#071016', '#10222a', '#7cc0b8', '#3f6f74']],
    ['drift', 'Drift', ['#edf0f7', '#b4cff2', '#d9c6ef', '#f5d9bb'], ['#0b0f17', '#22487a', '#432f78', '#1d5a66']],
    ['aurora', 'Aurora', ['#f2f4f9', '#a6d8c4', '#b6c6f0', '#e8cbe4'], ['#060a13', '#1e8c6c', '#2a52a3', '#5a2d79']],
    ['mesh', 'Mesh', ['#d6e4fa', '#f6dbe6', '#dcf0e4', '#f3e9cf'], ['#15223e', '#3a1e3c', '#11322d', '#2a2240']],
  ].map(([name, title, light, dark]) => Object.freeze({ name, title, light, dark }));

  // Each shader's GLSL ES body (wall/fields/, maps/, scenes/), below the
  // shared uniforms and corner mask that wall/gl.js puts on top.
  const sources = Object.create(null);

  function find(name) {
    return list.find((e) => e.name === name) || null;
  }

  // The four colors of `name`, black for a name not in the list (as Shaders.colors).
  function colors(name, dark) {
    const e = find(name);
    return e ? (dark ? e.dark : e.light) : ['#000000', '#000000', '#000000', '#000000'];
  }

  function define(name, body) {
    sources[name] = body;
  }

  window.IslaWall = { list: Object.freeze(list), sources, find, colors, define };
})();
