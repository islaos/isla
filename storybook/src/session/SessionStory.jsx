// The wrapper every session story shares: a history over sessionBase, the screen on its desk scaled to fit, live handlers when interactive, and a caption.
import { useRef } from 'react';
import { useHistory } from '../clock/history.js';
import { Hint } from '../kit/core/Specimen.jsx';
import { FitDesk, pointIn } from '../settings/parts/FitDesk.jsx';
import { inert, sessionAct } from './data/session-act.js';
import { deskSpec, SessionScreen } from './SessionScreen.jsx';

// `script` ([{at, state}] patches over sessionBase), `interactive`,
// `caption`.
export function SessionStory({ script, interactive = false, caption }) {
  const { history, time, state, send } = useHistory(script);
  const stage = useRef(null);
  const act = interactive ? sessionAct(state, send, stage, pointIn) : inert;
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
      <FitDesk width={deskSpec.width} height={deskSpec.height}>
        <SessionScreen state={state} time={time} history={history} act={act} live={interactive} stage={stage} />
      </FitDesk>
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}
