// Where the Viewer puts things: the well a picture or video fits in, the head, the transport and the folder strip, and the island size that holds them.

// ViewerFrame.qml:99-148: the head at x 12, y 16, 40 high; the body from
// y 68; the transport 52 high, 12 under the well; the docked strip 80
// high. Proposed: the well at most 880 x 440 so a video and its strip fit
// a 720 desk; the info panel 320 wide, 12 from the well (InfoPanel.qml);
// the viewer never wider than the Files app (1040).
export const viewerSpec = {
  pad: 12,
  headY: 16,
  head: 40,
  wellY: 68,
  wellMaxW: 880,
  wellMaxH: 440,
  minW: 680,
  maxW: 1040,
  gap: 12,
  transport: 52,
  strip: 80,
  panel: 320,
  radius: 28,
  wellRadius: 18,
};

const playable = (item) => item?.kind === 'video';

// The well's size for `item` ({px: [w, h]}) with the info panel `info`.
export function wellOf(item, info = false) {
  const s = viewerSpec;
  const [pw, ph] = item?.px ?? [4, 3];
  const maxW = Math.min(s.wellMaxW, s.maxW - s.pad * 2 - (info ? s.panel + s.gap : 0));
  const scale = Math.min(maxW / pw, s.wellMaxH / ph);
  return { w: Math.round(pw * scale), h: Math.round(ph * scale) };
}

// The viewer's body: {w, h} and where the well, transport and strip sit.
export function viewerBox(item, info = false) {
  const s = viewerSpec;
  const well = wellOf(item, info);
  const side = info ? s.panel + s.gap : 0;
  const w = Math.min(s.maxW, Math.max(s.minW, well.w + s.pad * 2 + side));
  const stage = w - s.pad * 2 - side;
  const wellX = s.pad + (stage - well.w) / 2;
  const transportY = s.wellY + s.wellMaxH + s.gap;
  const stripY = transportY + (playable(item) ? s.transport + s.gap : 0);
  const wellY = s.wellY + (s.wellMaxH - well.h) / 2;
  return {
    w,
    h: stripY + s.strip + s.pad,
    stage,
    well: { x: wellX, y: wellY, ...well },
    transportY,
    stripY,
    panelX: w - s.pad - s.panel,
  };
}

export const viewerSize = (item, info) => {
  const b = viewerBox(item, info);
  return { activity: 'viewer', w: b.w, h: b.h, r: viewerSpec.radius };
};

const mix = (a, b, p) => a + (b - a) * p;

// The body between the info panel shut (0) and open (1), so the well and
// the strip slide while the island widens on the same spring.
export function boxAt(item, p) {
  const a = viewerBox(item, false);
  const b = viewerBox(item, true);
  const well = {
    x: mix(a.well.x, b.well.x, p),
    y: mix(a.well.y, b.well.y, p),
    w: mix(a.well.w, b.well.w, p),
    h: mix(a.well.h, b.well.h, p),
  };
  const w = mix(a.w, b.w, p);
  return { ...a, w, stage: mix(a.stage, b.stage, p), well, panelX: w - viewerSpec.pad - viewerSpec.panel };
}
