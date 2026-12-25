// The frame every Calendar, Files and Viewer story stands in: a desk with the island over it, sized by PillMotion's springs from the history, an overlay layer for menus and toasts, and a caption.
import { Hint } from '../../kit/core/Specimen.jsx';
import { Desk, Island, islandAt } from '../../shell/launch/Island.jsx';

// The stage is `minWidth` wide exactly, so a scripted menu or a drag
// lands on the same spot at any canvas size. `history`, `time`; `sizeOf(state, t)` gives {activity, w, h, r};
// `children(body)` lays out the body; `overlay` floats on the desk (a
// positioned layer, the context menu's stage, or a function of the body
// for what sits under the island); `stage` its ref.
export function IslandStage({
  history,
  time,
  sizeOf,
  label,
  height = 720,
  minWidth = 1100,
  stage,
  bodyProps,
  overlay,
  children,
  caption,
}) {
  const body = islandAt(history, time, sizeOf);
  return (
    <div style={{ display: 'grid', gap: 14, justifyItems: 'center', paddingBottom: 16 }}>
      <div ref={stage} style={{ position: 'relative', width: minWidth }}>
        <Desk height={height}>
          <Island body={body} label={label} bodyProps={bodyProps}>
            {children(body)}
          </Island>
          {typeof overlay === 'function' ? overlay(body) : overlay}
        </Desk>
      </div>
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}

// Content `width` wide centred in a body `body.w` wide: the app stays put
// while the island grows around it (WebAppView.qml clips, never scales).
export const centred = (body, width) => ({ position: 'absolute', top: 0, left: (body.w - width) / 2, width });
