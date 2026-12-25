// Shell/Flows stories: the island end to end, closed to open to an app and back, a right click session in the hub, and the whole shell live from rest.
import { glyphs } from '../../kit/core/glyphs.js';
import { shellBase } from '../data/shell-state.js';
import { appSpot, hubContent } from '../hub/Hub.jsx';
import { hubLayout } from '../hub/hub-layout.js';
import { launch } from './shell-actions.js';
import { ShellStory, deskWidth, menuAt, scriptOf } from './ShellStory.jsx';

export default {
  title: 'Shell/Flows',
  component: ShellStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

// Rest, hover shows the strip, a click opens the hub, Chat launches from
// its tile, back to the hub, Esc to rest.
export const ClosedToApp = {
  args: {
    script: scriptOf({}, [
      { at: 0.5, state: { form: 'full' } },
      { at: 1.2, state: { view: 'hub', form: 'minimal' } },
      { at: 2.4, state: launch('chat') },
      { at: 4.2, state: { view: 'hub', launchFrom: null } },
      { at: 5.4, state: { view: 'rest' } },
    ]),
    caption: 'Closed, hovered, open, Chat launched from its tile, back to the hub, closed.',
  },
  parameters: { isla: { end: 6.6 } },
};

// Rest, the launcher, "ma" typed, Mail launched from its row, closed
// from inside the app straight to rest.
export const SearchToApp = {
  args: {
    script: scriptOf({}, [
      { at: 0.4, state: { view: 'launcher' } },
      { at: 1.1, state: { query: 'm' } },
      { at: 1.4, state: { query: 'ma' } },
      { at: 2.2, state: launch('mail', 'launcher', 0) },
      { at: 4.2, state: { view: 'rest' } },
    ]),
    caption:
      'Search, type "ma", Enter launches Mail from its row; a click on the desk closes the island from inside the app.',
  },
  parameters: { isla: { end: 5.4 } },
};

const center = deskWidth / 2;
const chat = appSpot(shellBase, 2);
const history = hubLayout(hubContent(shellBase)).sections.notifications;
const chatMenu = menuAt('app', 'chat', center + chat.x + 20, chat.y + 30);
const noteMenu = menuAt('note', 'n1', center - 60, history.y + 70);
const quitChat = shellBase.apps.map((a) => (a.id === 'chat' ? { ...a, running: false } : a));

// The hub, right click Chat, Quit; right click the Chat notification,
// mute Chat for an hour, a toast confirms it.
export const RightClick = {
  args: {
    script: scriptOf({ view: 'hub' }, [
      { at: 0.6, state: { menu: chatMenu } },
      { at: 1.8, state: { menu: null, apps: quitChat } },
      { at: 2.6, state: { menu: noteMenu } },
      {
        at: 3.8,
        state: {
          menu: null,
          notes: shellBase.notes.filter((n) => n.app !== 'Chat'),
          toast: { text: 'Chat muted for an hour', glyph: glyphs.bellOff, tone: 'neutral', at: 3.8 },
        },
      },
    ]),
    caption: 'Right click Chat and quit it (its dot goes); right click its notification and mute it.',
  },
  parameters: { isla: { end: 6.8 } },
};

export const Interactive = {
  args: {
    script: scriptOf({}),
    interactive: true,
    caption:
      'The whole shell: hover and click the island (or focus it and press Enter, or / for search), launch apps, right click anything, Esc steps back.',
  },
  parameters: { isla: { end: 1 } },
};
