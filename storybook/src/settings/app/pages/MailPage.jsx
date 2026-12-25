// The Mail page: the accounts Online Accounts holds, when new mail shows a banner (off, matching rules, all), and the rules themselves.
import { Button } from '../../../kit/buttons/Button.jsx';
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Group, GroupNote, SettingLine, choices } from '../../parts/Group.jsx';
import { EmptyGroup } from '../../parts/StateLines.jsx';
import { RowLead } from '../../parts/Marks.jsx';
import { g } from '../../parts/glyphs-extra.js';

const accounts = [{ id: 'work', name: 'Harbor Studio', address: 'sam@harborstudio.example', state: 'Connected' }];

// rules.js modeHint, word for word.
const hints = {
  off: "No banners for new mail, and no count on Home's Mail button.",
  all: "A banner for every new message in the Inbox. Home's Mail button counts every unread one.",
  rules:
    "A banner only for new messages in the Inbox that match a rule below. Home's Mail button counts the unread ones that match.",
  none: 'No rules yet: add one, or nothing shows a banner.',
};

// rules.js describe: "Primary, from ana@tidewater.example".
const describe = (r) =>
  [r.category, r.from && `from ${r.from}`, r.search && `matching ${r.search}`].filter(Boolean).join(', ') ||
  'Every new message';

function Rules({ p, act }) {
  const add = () =>
    act.pref('rules', [
      ...p.rules,
      {
        id: `r${Math.max(0, ...p.rules.map((r) => Number(r.id.slice(1)) || 0)) + 1}`,
        category: 'Any',
        from: '',
        search: '',
      },
    ]);
  if (!p.rules.length)
    return (
      <EmptyGroup
        glyph={g.mail}
        title="No rules yet"
        body="Without one, nothing shows a banner."
        action={{ label: 'Add rule', glyph: g.plus, onPress: add }}
      />
    );
  const drop = (id) =>
    act.pref(
      'rules',
      p.rules.filter((r) => r.id !== id),
    );
  return (
    <>
      {p.rules.map((r) => (
        <Row
          key={r.id}
          title={describe(r)}
          detail={r.search ? 'Category and Gmail search' : 'Category and sender'}
          leading={<RowLead glyph={g.bell} tint="accent" />}
          trailing={
            <Button variant="quiet" size="sm" onPress={() => drop(r.id)}>
              Remove
            </Button>
          }
        />
      ))}
      <div style={{ padding: '4px 4px 2px' }}>
        <Button variant="quiet" size="sm" glyph={g.plus} onPress={add}>
          Add rule
        </Button>
      </div>
    </>
  );
}

export function MailPage({ st, act, look }) {
  const p = st.prefs;
  const hint = p.mailMode === 'rules' && !p.rules.length ? hints.none : hints[p.mailMode];
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Accounts" look={look(0)}>
        {accounts.map((a) => (
          <Row
            key={a.id}
            title={a.name}
            detail={`${a.address}, ${a.state}`}
            leading={<RowLead glyph={g.mail} tint="accent" />}
          />
        ))}
        <div style={{ padding: '4px 4px 2px' }}>
          <Button
            variant="quiet"
            size="sm"
            glyph={g.openInNew}
            onPress={() => act.toast('Opened Online Accounts', g.openInNew)}
          >
            Online Accounts
          </Button>
        </div>
      </Group>
      <Group look={look(1)}>
        <SettingLine
          glyph={g.bell}
          title="Notifications"
          detail="Banners for new mail"
          control={
            <SegmentedControl
              label="Notifications"
              value={p.mailMode}
              onChange={(v) => act.pref('mailMode', v)}
              options={choices([
                ['off', 'Off'],
                ['rules', 'Matching rules'],
                ['all', 'All new mail'],
              ])}
            />
          }
        />
        <GroupNote>{hint}</GroupNote>
      </Group>
      {p.mailMode === 'rules' ? (
        <Group label="Rules" look={look(2)}>
          <Rules p={p} act={act} />
        </Group>
      ) : null}
    </div>
  );
}
