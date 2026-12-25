// The island and every layer it can show: the rest pill, the hub, the open app, the launcher, a notification's glance and banner, and the icon in flight.
import { Banner } from '../../notifications/banner/Banner.jsx';
import { NoteGlance } from '../../notifications/banner/NoteGlance.jsx';
import { notifSpec } from '../../notifications/data/notif-model.js';
import { RestLayer } from '../../shell/flows/Shell.jsx';
import { HubSheet } from '../../shell/hub/Hub.jsx';
import { Flier } from '../../shell/launch/Flier.jsx';
import { Island } from '../../shell/launch/Island.jsx';
import { Launcher } from '../../shell/launcher/Launcher.jsx';
import { projectHistory } from '../state.js';
import { Layer } from './layers.jsx';

export function IslandLayers({ tl, time, m, act, notif, nAct, body, pillProps, def, p, appId, aAct, apps, t }) {
  const { fly, on, nk, fresh } = t;
  const w = body.w;
  return (
    <Island body={body} label={`Isla, ${m.view === 'rest' ? 'at rest' : m.view}`} bodyProps={pillProps}>
      <RestLayer history={tl} time={time} state={m} act={act} />
      {on('hub') ? (
        <HubSheet history={tl} time={time} state={{ ...m, flying: fly > 0.002 }} width={w} act={act} />
      ) : null}
      {on('app') && def ? (
        <def.Surface history={projectHistory(tl, appId)} time={time} state={p} act={aAct} body={body} />
      ) : null}
      {on('launcher') ? <Launcher history={tl} time={time} state={m} width={w} act={act.launcher} autoFocus /> : null}
      <Layer k={nk('glance', 80)} body={body} inert={m.view !== 'notif' || notif.view !== 'glance'}>
        <div
          style={{ position: 'absolute', inset: 0, opacity: fresh, transform: `translateY(${(1 - fresh) * -10}px)` }}
        >
          {notif.note ? <NoteGlance state={notif} time={time} on={nAct.glance} /> : null}
        </div>
      </Layer>
      <Layer
        k={nk('banner')}
        width={notifSpec.banner.w}
        body={body}
        inert={m.view !== 'notif' || notif.view !== 'banner'}
      >
        {notif.note ? <Banner state={notif} time={time} on={nAct.banner} /> : null}
      </Layer>
      <Flier state={{ ...m, apps }} p={fly} width={w} settle to={{ x: 18 - w / 2, y: 12, size: 28 }} />
    </Island>
  );
}
