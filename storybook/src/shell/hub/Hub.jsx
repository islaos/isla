// The open island's sheet (shell/panel/ExpandedView.qml): the header and status buttons, media, glances, apps, tools and notifications, each a section revealed in turn.
import { changesOf } from '../../pill/motion/deck.js';
import { media as mediaFixture } from '../data/fixtures.js';
import { appGeometry, glanceGeometry, hubLayout, hubSpec, sectionWidth } from './hub-layout.js';
import { AppGrid } from './parts/AppGrid.jsx';
import { GlanceTiles } from './parts/GlanceTiles.jsx';
import { Header, StatusButtons, statusCaptions } from './parts/HubTop.jsx';
import { MediaCard } from './parts/MediaCard.jsx';
import { Notifications } from './parts/Notifications.jsx';
import { Section } from './parts/Section.jsx';
import { Tools } from './parts/Tools.jsx';
import { useRoving } from './parts/use-roving.js';

// What the sheet holds, for hubLayout.
export const hubContent = (st) => ({
  media: Boolean(st.media),
  glances: st.glances.length,
  apps: st.apps.length,
  notifications: st.notes.length,
  expanded: Boolean(st.expanded),
});

// The island's target while the hub is open.
export function hubSize(st) {
  return { activity: 'hub', w: hubSpec.width, h: hubLayout(hubContent(st)).height, r: hubSpec.radius };
}

// Where app `i`'s icon sits on the sheet, from the sheet's top centre:
// the launch flies it from here (proposed).
export function appSpot(st, i) {
  const layout = hubLayout(hubContent(st));
  const cols = appGeometry(st.apps.length).cols;
  const a = hubSpec.apps;
  const x = hubSpec.inset + a.inset + (i % cols) * (a.diameter + a.spacing);
  const y = layout.sections.apps.y + a.inset + Math.floor(i / cols) * (a.diameter + a.spacing);
  return { x: x - hubSpec.width / 2, y, size: a.diameter };
}

// The track at `fraction` of its 3:58 (a seek moves the time with it).
function seekTo(fraction) {
  if (fraction == null) return {};
  const secs = Math.round(fraction * 238);
  return { fraction, elapsed: `${Math.floor(secs / 60)}:${String(secs % 60).padStart(2, '0')}` };
}

// The roving focus of every section, kept in one place (HubKeys.qml).
function useSections(st) {
  const glances = glanceGeometry(st.glances.length);
  return {
    status: useRoving(3),
    media: useRoving(3),
    glances: useRoving(glances.tiles, hubSpec.tile.cols),
    apps: useRoving(st.apps.length, appGeometry(st.apps.length).cols),
    tray: useRoving(st.tray.length),
    tools: useRoving(5),
    notes: useRoving(st.notes.length),
  };
}

// `history`, `time`, `state` from useHistory (the shell's state: view,
// status, media, playing, glances, apps, tray, notes, dnd, expanded,
// hoverStatus, app, menu); `width` the body's current width, the sheet
// stays centred in it; `act` the handlers, absent in a still story.
export function HubSheet({ history, time, state: st, width, act = {} }) {
  const layout = hubLayout(hubContent(st));
  const sec = layout.sections;
  const keys = useSections(st);
  const open = (select) => changesOf(history, (s) => s.view === 'hub' && select(s));
  const place = (key, delay, label, extra = {}) => ({
    changes: open(() => true),
    time,
    delay,
    x: hubSpec.inset,
    y: sec[key].y,
    width: sectionWidth,
    height: sec[key].h,
    fromScale: hubSpec.sectionFromScale,
    label,
    ...extra,
  });
  const caption = st.hoverStatus >= 0 ? statusCaptions(st.status)[st.hoverStatus] : undefined;
  const menuOpen = Boolean(st.menu);
  const media = { ...mediaFixture, playing: st.playing, ...seekTo(st.fraction) };
  return (
    <div
      style={{
        position: 'absolute',
        top: 0,
        left: (width - hubSpec.width) / 2,
        width: hubSpec.width,
        height: layout.height,
      }}
    >
      <Section
        changes={open(() => true)}
        time={time}
        delay={hubSpec.delays.header}
        x={24}
        y={hubSpec.pad}
        width={230}
        height={hubSpec.header}
        origin="left"
      >
        <Header now={st.now} caption={caption} />
      </Section>
      <Section
        changes={open(() => true)}
        time={time}
        delay={hubSpec.delays.status}
        right={20}
        y={hubSpec.pad + 5}
        width={136}
        height={40}
        origin="right"
      >
        <StatusButtons
          status={st.status}
          onHover={act.hoverStatus}
          onToggle={act.toggleStatus}
          onVolume={act.volume}
          bind={keys.status.item}
        />
      </Section>
      <Section {...place('media', hubSpec.delays.media, 'Now playing')} changes={open((s) => Boolean(s.media))}>
        <MediaCard media={media} onToggle={act.togglePlay} onSkip={act.skip} onSeek={act.seek} bind={keys.media.item} />
      </Section>
      <Section {...place('glances', hubSpec.delays.glances)} changes={open((s) => s.glances.length > 0)}>
        <GlanceTiles
          glances={st.glances}
          width={sectionWidth}
          onOpen={act.openGlance}
          onMenu={(e, g) => act.menu?.(e, 'glance', g)}
          item={keys.glances.item}
        />
      </Section>
      <Section {...place('apps', hubSpec.delays.apps)}>
        <AppGrid
          apps={st.apps}
          width={sectionWidth}
          launching={st.view === 'app' || st.flying ? st.app : null}
          onOpen={act.openApp}
          onMenu={(e, app) => act.menu?.(e, 'app', app)}
          item={keys.apps.item}
          menuOpen={menuOpen}
        />
      </Section>
      <Section {...place('tools', hubSpec.delays.tools)}>
        <Tools
          tray={st.tray}
          width={sectionWidth}
          fresh={st.fresh}
          onTray={act.openTray}
          onTrayMenu={(e, app) => act.menu?.(e, 'tray', app)}
          onTool={act.tool}
          trayItem={keys.tray.item}
          toolItem={keys.tools.item}
          menuOpen={menuOpen}
        />
      </Section>
      <Section {...place('notifications', hubSpec.delays.notifications, 'Notification history')}>
        <Notifications
          notes={st.notes}
          rows={layout.rows}
          dnd={st.dnd}
          onOpen={act.openNote}
          onDismiss={act.dismiss}
          onMenu={(e, note) => act.menu?.(e, 'note', note)}
          onExpand={act.expand}
          onDnd={act.toggleDnd}
          onClear={act.clear}
          item={keys.notes.item}
        />
      </Section>
    </div>
  );
}
