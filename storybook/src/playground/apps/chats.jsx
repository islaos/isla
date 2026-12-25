// The four chat apps, each one built from the messaging area's own page, model and handlers.
import { glyphs } from '../../kit/core/glyphs.js';
import { DiscordPage } from '../../messaging/discord/Discord.jsx';
import { discordBase } from '../../messaging/discord/discord-data.js';
import { SlackPage } from '../../messaging/slack/Slack.jsx';
import { slackBase } from '../../messaging/slack/slack-data.js';
import { TelegramPage } from '../../messaging/telegram/Telegram.jsx';
import { tgBase } from '../../messaging/telegram/telegram-data.js';
import { WhatsAppPage } from '../../messaging/whatsapp/WhatsApp.jsx';
import { waBase } from '../../messaging/whatsapp/whatsapp-data.js';
import { chatBase } from '../../messaging/parts/chat-model.js';
import { frameSpec, panelBody } from '../../messaging/parts/chat-spec.js';
import { PanelPage } from '../../messaging/parts/frame/Panel.jsx';
import { chatAct, chatKeys } from '../../messaging/parts/frame/chat-act.js';
import { menuItemsOf } from '../../messaging/parts/menus.js';
import { toHub } from './shared.jsx';

function chatApp(id, name, glyph, tone, seed, Page, options, extend) {
  return {
    id,
    name,
    glyph,
    tone,
    base: () => ({ ...chatBase, ...seed }),
    view: (_sub, open) => ({ open }),
    closes: (patch) => (patch.open === false ? toHub : {}),
    size: () => ({ activity: 'app', ...panelBody(id), r: frameSpec.radius }),
    act: (p, send, stage) => {
      const base = { ...chatAct(p, send, stage), ...options };
      return { ...base, ...(extend ? extend(base, p) : {}) };
    },
    keys: (p, act) => chatKeys(p, act),
    layered: (p, act) =>
      Boolean(p.switcher || p.replyTo || p.editing || p.thread || p.call || p.watching || (p.chat && act.escCloses)),
    menu: (p) => ({
      open: Boolean(p.menu),
      items: menuItemsOf(p, options),
      label: p.menu?.kind === 'chat' ? 'Chat actions' : 'Message actions',
    }),
    toast: (p) => (p.toast ? { ...p.toast, undo: Boolean(p.undo) } : null),
    Surface: ({ history, time, state, act, body }) => (
      <PanelPage app={id} body={body}>
        <Page history={history} time={time} state={state} act={act} />
      </PanelPage>
    ),
  };
}

const callOf = (base) => ({
  call: (kind) => base.patch((st, at) => ({ call: { chat: st.chat, kind, at, camera: kind === 'video' } })),
});

export const chats = [
  chatApp(
    'whatsapp',
    'WhatsApp',
    glyphs.whatsapp,
    1,
    waBase,
    WhatsAppPage,
    { escCloses: true, foldable: true },
    callOf,
  ),
  chatApp('slack', 'Slack', glyphs.slack, 3, slackBase, SlackPage, { thread: true }),
  chatApp('discord', 'Discord', glyphs.discord, 4, discordBase, DiscordPage, {}),
  chatApp('telegram', 'Telegram', glyphs.telegram, 0, tgBase, TelegramPage, { escCloses: true }, callOf),
];
