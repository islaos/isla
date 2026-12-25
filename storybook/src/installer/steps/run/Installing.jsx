// Installing: four stages, one bar, and the log folded away; a failure keeps the log open and offers Try again.
import { Button, Spinner, glyphs } from '../../../kit';
import { Glyph } from '../../../pill/content/bits.jsx';
import { Banner } from '../../parts/Cards.jsx';
import { diskById } from '../../data/fixtures.js';
import { lines, progressOf, stages, total } from '../../data/log.js';

function Mark({ state }) {
  if (state === 'now') return <Spinner size={20} label="In progress" />;
  const done = state === 'done';
  return (
    <span
      style={{
        width: 20,
        height: 20,
        borderRadius: 10,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: done ? 'var(--isla-accent)' : state === 'failed' ? 'var(--isla-danger)' : 'var(--isla-fill)',
      }}
    >
      <Glyph
        code={done ? glyphs.check : state === 'failed' ? glyphs.close : glyphs.chevronRight}
        size={12}
        color={
          done ? 'var(--isla-inkOnAccent)' : state === 'failed' ? 'var(--isla-inkOnDanger)' : 'var(--isla-inkFaint)'
        }
      />
    </span>
  );
}

export function Installing({ st, set, elapsed, onRetry, onBack }) {
  const p = progressOf(elapsed, st.failAt);
  const d = diskById(st.disk);
  const shown = lines(`/dev/${d.id}`, st.host).filter(([at]) => at <= p.t);
  return (
    <>
      {p.failed ? (
        <Banner
          tone="danger"
          title={`The install stopped while ${stages[p.stage].title.toLowerCase()}.`}
          action={
            <Button size="sm" variant="primary" glyph={glyphs.reload} onPress={onRetry}>
              Try again
            </Button>
          }
        >
          The disk was not finished, so nothing on it can be trusted. Read the log below, then try again or go back to
          change the layout.
        </Banner>
      ) : null}
      <ol
        aria-label="Stages"
        style={{
          listStyle: 'none',
          margin: p.failed ? '16px 0' : '0 0 16px',
          padding: 0,
          display: 'flex',
          flexDirection: 'column',
          gap: 4,
        }}
      >
        {stages.map((s, i) => {
          const state = i < p.stage || p.finished ? 'done' : i === p.stage ? (p.failed ? 'failed' : 'now') : 'todo';
          return (
            <li
              key={s.id}
              aria-current={state === 'now' ? 'step' : undefined}
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 12,
                height: 36,
                fontSize: 14,
                fontWeight: state === 'now' ? 700 : 400,
                color:
                  state === 'todo'
                    ? 'var(--isla-inkFaint)'
                    : state === 'failed'
                      ? 'var(--isla-danger)'
                      : 'var(--isla-ink)',
              }}
            >
              <Mark state={state} />
              {state === 'done' ? s.done : s.title}
            </li>
          );
        })}
      </ol>
      <div
        role="progressbar"
        aria-label="Installation progress"
        aria-valuenow={Math.round(p.fraction * 100)}
        aria-valuemin={0}
        aria-valuemax={100}
        style={{ height: 8, borderRadius: 4, background: 'var(--isla-fill)', overflow: 'hidden' }}
      >
        <div
          style={{
            height: '100%',
            background: p.failed ? 'var(--isla-danger)' : 'var(--isla-accent)',
            transform: `scaleX(${p.fraction})`,
            transformOrigin: 'left center',
          }}
        />
      </div>
      <p style={{ margin: '8px 0 0', fontSize: 12, color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}>
        {p.failed
          ? 'Stopped'
          : `${Math.round(p.fraction * 100)}%, about ${Math.ceil(p.left * 24)} seconds left (this mock runs ${total} seconds, the real one takes minutes)`}
      </p>
      <Button
        variant="quiet"
        size="sm"
        trailing={st.logOpen || p.failed ? glyphs.chevronDown : glyphs.chevronRight}
        onPress={() => set({ logOpen: !st.logOpen })}
        style={{ marginTop: 12, marginLeft: -12 }}
      >
        Details
      </Button>
      {st.logOpen || p.failed ? (
        <pre
          aria-label="Installer log"
          tabIndex={0}
          style={{
            margin: '4px 0 0',
            height: p.failed ? 120 : 150,
            overflow: 'auto',
            padding: 12,
            borderRadius: 16,
            background: 'var(--isla-well)',
            fontFamily: 'var(--isla-mono)',
            fontSize: 12,
            lineHeight: '17px',
            color: 'var(--isla-inkDim)',
            whiteSpace: 'pre-wrap',
          }}
        >
          {shown.map(([, t]) => `$ ${t}`).join('\n')}
          {p.failed ? (
            <span
              style={{ color: 'var(--isla-danger)' }}
            >{`\nerror: cannot write to /mnt/nix/store: No space left on device\nnixos-install exited with status 1`}</span>
          ) : null}
        </pre>
      ) : null}
      {p.failed ? (
        <Button variant="quiet" size="sm" style={{ marginTop: 8, marginLeft: -12 }} onPress={onBack}>
          Back to the summary
        </Button>
      ) : null}
    </>
  );
}
