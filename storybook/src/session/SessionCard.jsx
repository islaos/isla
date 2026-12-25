// The card both screens share (shell/lock/LockCard.qml, CardChrome.qml): clock, who, the slot (password form, account list or countdown) and the footer.
import { useState } from 'react';
import { useSpringOf } from '../clock/history.js';
import { facts, people, when } from './data/fixtures.js';
import { personOf, phaseOf, shakeAt, secondsLeft, sinceSlot, slotHeight, slotOf } from './data/session-state.js';
import { ClockBlock } from './parts/ClockBlock.jsx';
import { FieldLine } from './parts/FieldLine.jsx';
import { Footer } from './parts/Footer.jsx';
import { Media } from './parts/Media.jsx';
import { PasswordField } from './parts/PasswordField.jsx';
import { Countdown } from './parts/PowerMenu.jsx';
import { UserList } from './parts/UserList.jsx';
import { Who } from './parts/Who.jsx';
import spec from './session.spec.json';

const slotSpring = { ...spec.card.inSpring, epsilon: 0.05 };

function Slot({ state, phase, time, act, live, fade }) {
  const [dom, setDom] = useState(false);
  const kind = slotOf(state);
  const greeter = state.mode === 'greeter';
  const pane = { opacity: Math.min(1, fade / 0.18) };
  if (kind === 'power')
    return (
      <div style={pane}>
        <Countdown
          action={state.power.action}
          left={secondsLeft(state.power, time)}
          onCancel={act.cancelPower}
          onNow={act.cancelPower}
        />
      </div>
    );
  if (kind === 'picker')
    return (
      <div style={pane}>
        <UserList
          people={people.slice(0, state.users)}
          current={state.user}
          onPick={act.pick}
          focused={state.focusUser}
        />
      </div>
    );
  return (
    <div style={pane}>
      <PasswordField
        value={state.text}
        onChange={act.type}
        onSubmit={act.submit}
        onEscape={act.escape}
        onCaps={act.caps}
        busy={phase.busy}
        failed={phase.failed}
        focused={live ? dom : state.focused}
        shakeX={shakeAt(phase.shake)}
        live={live}
        actionLabel={greeter ? 'Sign in' : 'Unlock'}
        busyText={greeter ? 'Signing in' : 'Unlocking'}
        onFocusChange={setDom}
      />
      <FieldLine failure={phase.failed ? 'wrong' : ''} caps={state.caps} />
    </div>
  );
}

// `state`, `time`, `history` (to replay the slot's spring), `act`, `live`.
export function SessionCard({ state, time, history, act, live }) {
  const phase = phaseOf(state, time);
  const height = useSpringOf(history, slotHeight, slotSpring);
  const greeter = state.mode === 'greeter';
  const { card } = spec;
  return (
    <div
      style={{
        width: card.width,
        boxSizing: 'border-box',
        padding: card.pad,
        borderRadius: card.radius,
        background: 'var(--isla-sheet)',
        boxShadow: '0 24px 64px var(--isla-shadow)',
        display: 'grid',
        gap: card.gap,
        color: 'var(--isla-ink)',
        opacity: 1 - phase.leave,
        transform: `translateY(${phase.leave * 8}px) scale(${1 - phase.leave * 0.03})`,
      }}
    >
      <ClockBlock time={when.time} date={when.date} weather={state.weather ? facts.weather : ''} />
      <Who
        person={personOf(state.user)}
        switchable={greeter && state.users > 1}
        open={state.picker}
        onPress={act.togglePicker}
        forced={state.focusWho ? { focus: true } : undefined}
      />
      <div style={{ height }}>
        <Slot state={state} phase={phase} time={time} act={act} live={live} fade={sinceSlot(history, time)} />
      </div>
      {state.media ? <Media track={facts.media} playing onToggle={act.toast} /> : null}
      <Footer
        mode={state.mode}
        layout={state.layout}
        hidden={state.hidden}
        focus={state.focusFooter}
        onLayout={act.layout}
        onPower={act.openMenu}
        onAction={act.power}
      />
    </div>
  );
}
