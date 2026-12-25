// Slack's thread sheet (slack-final: 400 wide on the card, radius 22): the parent message, a replies rule, the replies and a composer that answers in the thread.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { messageOf } from '../parts/chat-model.js';
import { chatGlyphs as g } from '../parts/glyphs.js';
import { Thread } from '../parts/thread/Thread.jsx';
import { Composer } from '../parts/thread/Composer.jsx';
import { me } from '../parts/people.js';
import { slackFlat } from './slack-data.js';

// The patch a reply in the thread makes at story time `at`: the reply,
// the parent's count and faces, the draft cleared.
export function threadReply(st, at) {
  const body = st.threadDraft.trim();
  if (!body || !st.thread) return {};
  const reply = { id: `tr-${Math.round(at * 1000)}`, from: 'me', text: body, time: '14:32', at };
  const parent = messageOf(st, st.thread);
  const replies = parent?.replies ?? { count: 0, who: [], last: 'just now' };
  const who = replies.who.includes(me) ? replies.who : [...replies.who, me];
  return {
    threads: { ...st.threads, [st.thread]: [...(st.threads[st.thread] ?? []), reply] },
    messages: {
      ...st.messages,
      [st.chat]: st.messages[st.chat].map((m) =>
        m.id === st.thread ? { ...m, replies: { count: replies.count + 1, who, last: 'just now' } } : m,
      ),
    },
    threadDraft: '',
  };
}

export function ThreadSheet({ state: st, act, time }) {
  const parent = messageOf(st, st.thread);
  if (!parent) return null;
  const replies = st.threads[st.thread] ?? [];
  const list = [
    { ...parent, replies: undefined },
    {
      ...replies[0],
      id: replies[0]?.id ?? 'none',
      day: `${replies.length} ${replies.length === 1 ? 'reply' : 'replies'}`,
    },
    ...replies.slice(1),
  ].filter((m) => m.text);
  const sheetAct = { ...act, patch: act.patch, reply: undefined };
  return (
    <section
      aria-label="Thread"
      style={{
        height: '100%',
        display: 'flex',
        flexDirection: 'column',
        borderRadius: 22,
        background: 'var(--isla-raised)',
        overflow: 'hidden',
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, height: 52, padding: '0 8px 0 16px' }}>
        <span style={{ fontSize: 16, fontWeight: 700, color: 'var(--isla-ink)' }}>Thread</span>
        <span style={{ flex: 1, fontSize: 12.5, color: 'var(--isla-inkDim)' }}>#{st.chat}</span>
        <CircleButton
          glyph={g.close}
          label="Close thread (Esc)"
          size={32}
          variant="quiet"
          onPress={act.patch ? () => act.patch({ thread: null }) : undefined}
        />
      </div>
      <div style={{ flex: 1, minHeight: 0 }}>
        <Thread list={list} flat {...slackFlat} state={st} act={act.menu ? sheetAct : {}} time={time} />
      </div>
      <div style={{ padding: '0 12px 12px' }}>
        <Composer
          boxed
          voice={false}
          draft={st.threadDraft}
          placeholder="Reply…"
          onDraft={act.patch ? (t) => act.patch({ threadDraft: t }) : undefined}
          onSend={act.patch ? () => act.patch(threadReply) : undefined}
        />
      </div>
    </section>
  );
}
