// Applies the island palette as --isla-* custom properties on <html>.
// The launcher (isla-whatsapp.mjs) writes the palette from
// $XDG_CONFIG_HOME/isla/colors.json into chrome.storage.local
// through the DevTools pipe, and rewrites it whenever that file changes, so
// a theme change repaints the open page without a reload.
"use strict";

const KEYS = ["primary", "on_primary", "secondary", "surface", "surface_container",
  "surface_container_high", "on_surface", "on_surface_variant", "outline", "error"];

function rgbTriplet(hex) {
  const m = /^#?([0-9a-f]{6})$/i.exec(hex || "");
  if (!m) return null;
  const n = parseInt(m[1], 16);
  return `${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255}`;
}

// A <style> element rather than inline properties on <html>: WhatsApp owns
// the style attribute of <html> (it writes its splash colors there).
function apply(colors) {
  if (!colors) return;
  const decls = [];
  for (const key of KEYS) {
    const rgb = rgbTriplet(colors[key]);
    if (!rgb) continue;
    const name = "--isla-" + key.replace(/_/g, "-");
    decls.push(`${name}: ${colors[key]} !important;`, `${name}-rgb: ${rgb} !important;`);
  }
  let el = document.getElementById("isla-colors");
  if (!el) {
    el = document.createElement("style");
    el.id = "isla-colors";
    document.documentElement.appendChild(el);
  }
  el.textContent = `html:root { ${decls.join(" ")} }`;
}

chrome.storage.local.get("colors").then(({ colors }) => apply(colors));
chrome.storage.onChanged.addListener((changes, area) => {
  if (area === "local" && changes.colors) apply(changes.colors.newValue);
});
