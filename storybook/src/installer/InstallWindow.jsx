// The installer window: the rail and the page of the current step, with Enter and Escape for Next and Back.
import { Footer, Page } from './parts/Page.jsx';
import { Rail } from './parts/Rail.jsx';
import { Window } from './parts/Stage.jsx';
import { copy } from './data/copy.js';
import { blocker, nextLabel, plan } from './data/state.js';
import { Blocked } from './steps/run/Blocked.jsx';
import { Done } from './steps/run/Done.jsx';
import { Installing } from './steps/run/Installing.jsx';
import { pages } from './steps/index.js';

const hasFooter = (id) => id !== 'installing' && id !== 'done';

export function InstallWindow({ m, onExit, onRestart }) {
  const { st, go, next, back } = m;
  const key = (e) => {
    if (e.defaultPrevented || e.target.tagName === 'BUTTON' || (e.target.tagName === 'INPUT' && st.step === 'keyboard')) return;
    if (e.key === 'Enter' && hasFooter(st.step)) { e.preventDefault(); next(); }
    if (e.key === 'Escape' && hasFooter(st.step)) { e.preventDefault(); back(); }
  };
  const dest = st.step === 'summary' && plan(st).destructive;
  const footer = hasFooter(st.step) && st.uefi ? <Footer canBack onBack={back} blocked={blocker(st)} label={nextLabel(st)} onNext={next} destructive={dest} /> : null;
  const [title, subtitle] = st.uefi ? copy[st.step] : ['Cannot install here', 'The firmware is not supported.'];
  return (
    <Window label="Install islaOS">
      <div onKeyDown={key} style={{ position: 'absolute', inset: 0 }}>
        <Rail step={st.step} locked={st.step === 'installing' || st.step === 'done' || !st.uefi} onPick={(id) => go(id, -1)} onExit={onExit} />
        <Page id={st.uefi ? st.step : 'uefi'} dir={st.dir} title={title} subtitle={subtitle} footer={footer}>
          <Content m={m} onExit={onExit} onRestart={onRestart} />
        </Page>
      </div>
    </Window>
  );
}

function Content({ m, onExit, onRestart }) {
  const { st, set, elapsed, time } = m;
  const Body = pages[st.step];
  if (!st.uefi) return <Blocked kind="uefi" onAction={() => set({ uefi: true })} />;
  if (st.step === 'done') return <Done st={st} onRestart={onRestart} onTry={onExit} />;
  if (st.step === 'installing') {
    const retry = () => set({ failAt: null, startedAt: time, attempt: st.attempt + 1 });
    return <Installing st={st} set={set} elapsed={elapsed} onRetry={retry} onBack={() => set({ step: 'summary', dir: -1, failAt: null })} />;
  }
  return Body ? <Body st={st} set={set} /> : null;
}
