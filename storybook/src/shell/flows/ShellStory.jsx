// The story wrapper every Shell screen shares: a history over shellBase, the Shell on its desk, the handlers when the story is interactive and a caption under it.
import { useRef } from 'react';
import { useHistory } from '../../clock/history.js';
import { Hint } from '../../kit/core/Specimen.jsx';
import { shellBase } from '../data/shell-state.js';
import { Shell } from './Shell.jsx';
import { shellAct } from './shell-act.js';

export const deskWidth = 760;

// `script` ([{at, state}] patches over shellBase), `interactive`,
// `height` of the desk, `caption`.
export function ShellStory({ script, interactive = false, height = 640, caption }) {
  const { history, time, state, send } = useHistory(script);
  const stage = useRef(null);
  const act = interactive ? shellAct(state, send, stage) : {};
  return (
    <div style={{ display: 'grid', gap: 14, justifyItems: 'center', paddingBottom: 16 }}>
      <Shell history={history} time={time} state={state} act={act} stage={stage} width={deskWidth} height={height} />
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}

// A script that starts from shellBase with `patch`, then the `steps`.
export const scriptOf = (patch = {}, steps = []) => [{ at: 0, state: { ...shellBase, ...patch } }, ...steps];

// A still story of the shell in `patch`.
export const still = (patch, caption, height) => ({ args: { script: scriptOf(patch), caption, height } });

// A scripted menu opened at (`x`, `y`) on the desk.
export const menuAt = (kind, id, x, y, height = 640, item) => ({
  kind,
  id,
  item,
  x,
  y,
  bounds: { width: deskWidth, height },
});
