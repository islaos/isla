// Settings, Mail: which new mail shows a banner (Off, Matching rules, All new mail), the rules themselves, and the accounts Mail reads (apps/settings/pages/mail/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  // rules.js's modes, categories and account states.
  const MODES = [['off', 'Off'], ['rules', 'Matching rules'], ['all', 'All new mail']];
  const CATEGORIES = [['', 'Any'], ['primary', 'Primary'], ['social', 'Social'], ['promotions', 'Promotions'], ['updates', 'Updates'], ['forums', 'Forums']];
  const STATES = { ok: 'Connected', reauth: 'Sign in again in Online Accounts' };

  const defaults = () => ({
    mode: 'rules',
    rules: [
      { category: 'primary', from: '', query: '' },
      { category: '', from: 'billing@tidewater.io', query: 'has:attachment' },
    ],
    accounts: [
      { email: 'noa.ferreira@fernpost.com', state: 'ok' },
      { email: 'noa@estudio-calado.pt', state: 'reauth' },
    ],
  });

  function modeHint(p) {
    if (p.mode === 'off') return "No banners for new mail, and no count on Home's Mail button.";
    if (p.mode === 'all') return "A banner for every new message in the Inbox. Home's Mail button counts every unread one.";
    if (!p.rules.length) return 'No rules yet: add one, or nothing shows a banner.';
    return "A banner only for new messages in the Inbox that match a rule below. Home's Mail button counts the unread ones that match.";
  }

  function ruleLine(rule) {
    const parts = [];
    if (rule.category) parts.push(CATEGORIES.find((x) => x[0] === rule.category)[1]);
    if (rule.from) parts.push('from ' + rule.from);
    if (rule.query) parts.push('matching ' + rule.query);
    return parts.length ? parts.join(', ') : 'Every new message';
  }

  // RuleCard.qml: the summary and Remove, the category, From and the Gmail
  // search; a field keeps what was typed on Enter or on leaving it.
  function ruleCard(c, p, rule, i) {
    const remove = st.pill('Remove', { small: true, key: 'rule-rm-' + i, onClick: () => {
      p.rules.splice(i, 1);
      c.redraw();
    } });
    const field = (key, glyph, label, placeholder) => {
      const f = st.field({ glyph, label, placeholder, value: rule[key], key: 'rule-' + key + i, onEnter: (v) => {
        rule[key] = v;
        c.redraw();
      } });
      f.input.addEventListener('change', () => {
        rule[key] = f.input.value.trim();
        head.firstChild.textContent = 'Rule ' + (i + 1) + ': ' + ruleLine(rule);
      });
      return f.el;
    };
    const head = h('div', 'st-rule-head', [h('b', null, 'Rule ' + (i + 1) + ': ' + ruleLine(rule)), remove]);
    const cat = st.seg('Category', CATEGORIES, rule.category, (v) => {
      rule.category = v;
      head.firstChild.textContent = 'Rule ' + (i + 1) + ': ' + ruleLine(rule);
    }, 'rule-cat' + i);
    return h('div', 'st-rule', [
      head,
      h('div', 'st-rule-cat', cat),
      field('from', 'mail', 'From', 'From: a name or an address'),
      field('query', 'magnify', 'Gmail search', 'Gmail search, optional (has:attachment, subject:invoice)'),
    ]);
  }

  function accounts(c, p) {
    const rows = p.accounts.map((a) => st.row({ glyph: 'mail', tone: a.state === 'ok' ? null : 'danger', title: a.email, sub: STATES[a.state], subTone: a.state === 'ok' ? null : 'danger' }));
    const online = st.pill('Online Accounts', { small: true, glyph: 'account', key: 'online', onClick: () => c.toast('Online Accounts opens on the desktop') });
    return st.group([st.caption('Accounts'), ...rows, h('div', 'st-pad', online)]);
  }

  window.IslaParts.stPages.mail = (c) => {
    const p = c.state('mail', defaults);
    const mode = st.seg('Notifications', MODES, p.mode, (v) => {
      p.mode = v;
      c.redraw();
    }, 'mail-mode');
    const top = st.group([st.row({ glyph: 'mail', title: 'Notifications', sub: 'Banners for new mail', end: [mode] }), st.hint(modeHint(p))]);
    let rules = null;
    if (p.mode === 'rules') {
      const add = st.pill('Add rule', { small: true, glyph: 'plus', key: 'rule-add', onClick: () => {
        p.rules.push({ category: '', from: '', query: '' });
        c.redraw();
      } });
      rules = st.group([
        st.caption('Rules', add),
        ...p.rules.map((r, i) => ruleCard(c, p, r, i)),
        st.hint('A new message shows a banner when it matches any rule. Within a rule, every part you set must match; a rule with nothing set matches every message. From takes a name or an address; the search takes Gmail\'s own words (from:, subject:, has:attachment, label:).'),
      ]);
    }
    return st.page([top, rules, accounts(c, p)]);
  };
})();
