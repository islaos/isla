// The story wrapper every settings screen shares: a history over settingsBase, the island on its desk, live handlers when interactive, and a caption.
import { useRef } from 'react';
import { useHistory } from '../../clock/history.js';
import { Hint } from '../../kit/core/Specimen.jsx';
import { inert, settingsAct } from '../data/settings-act.js';
import { deskSpec, SettingsShell } from './SettingsShell.jsx';

// `script` ([{at, state}] patches over settingsBase), `interactive`,
// `caption`.
export function SettingsStory({ script, interactive = false, caption }) {
  const { history, time, state, send } = useHistory(script);
  const stage = useRef(null);
  const act = interactive ? settingsAct(state, send, stage) : inert;
  return (
    <div
      style={{
        display: 'grid',
        gap: 14,
        justifyItems: 'center',
        paddingBottom: 16,
        width: '100%',
        maxWidth: deskSpec.width,
        margin: '0 auto',
      }}
    >
      <SettingsShell history={history} time={time} state={state} act={act} stage={stage} />
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}

// A scripted menu at (`x`, `y`) on the desk.
export const menuAt = (kind, id, x, y) => ({
  kind,
  id,
  x,
  y,
  bounds: { width: deskSpec.width, height: deskSpec.height },
});
