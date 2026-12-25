// The whole installer as one interactive mock: boot choice, the live desktop, the install window and the restart.
import { Button } from '../kit';
import { InstallWindow } from './InstallWindow.jsx';
import { Stage } from './parts/Stage.jsx';
import { LiveDesktop } from './boot/LiveDesktop.jsx';
import { Welcome } from './boot/Welcome.jsx';
import { useInstaller } from './use-installer.js';

// `phase` starts on welcome, live or install; `initial` patches the state; `elapsed` pins the install clock (a still story).
export function Installer({ phase: first = 'welcome', initial = {}, elapsed, openLauncher }) {
  const m = useInstaller(first, initial, elapsed);
  const { phase, setPhase } = m;
  if (phase === 'welcome')
    return (
      <Stage>
        <Welcome onChoose={(c) => setPhase(c === 'try' ? 'live' : 'install')} />
      </Stage>
    );
  if (phase === 'live')
    return (
      <Stage>
        <LiveDesktop onInstall={() => setPhase('install')} openLauncher={openLauncher} />
      </Stage>
    );
  if (phase === 'restarted')
    return (
      <Stage>
        <Restarted onAgain={m.again} />
      </Stage>
    );
  return (
    <Stage>
      <InstallWindow m={m} onExit={() => setPhase('live')} onRestart={() => setPhase('restarted')} />
    </Stage>
  );
}

function Restarted({ onAgain }) {
  return (
    <div
      style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 16,
        textAlign: 'center',
      }}
    >
      <h2 style={{ margin: 0, fontSize: 28 }}>Restarting</h2>
      <p style={{ margin: 0, maxWidth: 360, fontSize: 14, color: 'var(--isla-inkDim)' }}>
        The real installer reboots the machine here, into the installed system. This mock stops.
      </p>
      <Button onPress={onAgain}>Start the mock again</Button>
    </div>
  );
}
