// Settings, Network: the wired connection, Wi-Fi with the connected, known and other networks and the password form, then the VPN row (control/network/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  // Invented networks; `bars` 1 to 4 is the signal glyph.
  const defaults = () => ({
    wifi: true,
    current: 'Casa Alta',
    open: false,
    form: null,
    error: '',
    nets: [
      { name: 'Casa Alta', security: 'WPA2', bars: 4, saved: true },
      { name: 'Biblioteca Norte', security: 'WPA2', bars: 2, saved: true },
      { name: 'Café Ventana', security: '', bars: 3, saved: true },
      { name: 'Andar 3', security: 'WPA3', bars: 3, saved: false },
      { name: 'Lumen-5G', security: 'WPA2', bars: 2, saved: false },
      { name: 'Oficina Rua 9', security: 'WPA2 Enterprise', bars: 1, saved: false },
    ],
  });

  const security = (n) => n.security || 'Open network';
  const line = (n) => (n.saved ? 'Saved, ' + (n.security ? n.security : 'open network') : security(n));

  // DetailsGrid.qml: two columns of what the connection is, then Forget
  // network and Disconnect.
  function details(c, p, net) {
    const cells = [
      ['Signal', (net.bars * 21 + 1) + '%, 5 GHz'], ['Security', security(net)], ['IP address', '192.168.18.47'],
      ['Gateway', '192.168.18.1'], ['DNS', '192.168.18.1'], ['Speed', '866 Mb/s'],
    ];
    const grid = h('dl', 'st-details', cells.map(([k, v]) => h('div', null, [h('dt', null, k), h('dd', null, v)])));
    const forget = st.pill('Forget network', { small: true, key: 'net-forget', onClick: () => {
      net.saved = false;
      p.current = null;
      p.open = false;
      c.toast('Forgot ' + net.name);
      c.redraw();
    } });
    const off = st.pill('Disconnect', { small: true, key: 'net-off', onClick: () => {
      p.current = null;
      p.open = false;
      c.redraw();
    } });
    return h('div', 'st-open', [grid, h('div', 'st-buttons', [forget, off])]);
  }

  function join(c, p, net) {
    p.current = net.name;
    p.form = null;
    p.error = '';
    net.saved = true;
    c.toast('Connected to ' + net.name);
    c.redraw();
  }

  // PasswordForm.qml: the field, Show, Cancel and Connect; a short key never
  // leaves the form.
  function form(c, p, net) {
    const field = st.field({ glyph: 'lock', type: 'password', label: 'Password', placeholder: 'Password', key: 'net-pass', onEnter: (v) => connect(v) });
    function connect(v) {
      p.error = v.length < 8 ? 'Wi-Fi passwords have at least 8 characters.' : v.length > 64 ? 'Wi-Fi passwords have at most 63 characters, or 64 hex digits.' : '';
      if (p.error) {
        msg.textContent = p.error;
        field.fail(true);
        return;
      }
      join(c, p, net);
    }
    const show = st.pill('Show', { small: true, onClick: () => {
      const hidden = field.input.type === 'password';
      field.input.type = hidden ? 'text' : 'password';
      show.querySelector('span').textContent = hidden ? 'Hide' : 'Show';
    } });
    const msg = st.hint(p.error, 'danger');
    const cancel = st.pill('Cancel', { small: true, onClick: () => {
      p.form = null;
      c.redraw();
    } });
    const ok = st.pill('Connect', { small: true, primary: true, onClick: () => connect(field.input.value) });
    setTimeout(() => field.input.focus({ preventScroll: true }), 0);
    return h('div', 'st-open', [h('div', 'st-form-line', [field.el, show]), msg, h('div', 'st-buttons', [cancel, ok])]);
  }

  function netRow(c, p, net) {
    const click = () => {
      if (net.security.includes('Enterprise')) {
        p.form = null;
        p.error = 'Set up ' + net.name + ' in More settings first.';
      } else if (net.saved || !net.security) return join(c, p, net);
      else p.form = p.form === net.name ? null : net.name;
      c.redraw();
    };
    const r = st.row({ glyph: 'wifi_' + net.bars, title: net.name, sub: line(net), trail: net.security ? 'lock' : null, key: 'net-' + net.name, onClick: click, expanded: p.form === net.name });
    const out = [r];
    if (p.form === net.name) out.push(form(c, p, net));
    if (p.error && !p.form && net.security.includes('Enterprise')) out.push(st.hint(p.error, 'danger'));
    return out;
  }

  function wifiGroup(c, p) {
    const sw = st.switchRow({ glyph: 'wifi', onTone: 'accent', title: 'Wi-Fi', on: p.wifi, key: 'wifi', sub: (on) => (!on ? 'Off' : p.current ? 'Connected to ' + p.current : 'On, not connected'), onChange: (on) => {
      p.wifi = on;
      p.form = null;
      c.redraw();
    } });
    if (!p.wifi) return st.group([sw, st.hint('Wi-Fi is off. Turn it on to see networks.')]);
    const cur = p.nets.find((n) => n.name === p.current);
    const rest = p.nets.filter((n) => n !== cur);
    const items = [sw];
    if (cur) {
      items.push(st.row({ glyph: 'wifi_' + cur.bars, tone: 'accent', title: cur.name, sub: 'Connected', subTone: 'accent', trail: 'information', key: 'net-cur', expanded: p.open, onClick: () => {
        p.open = !p.open;
        c.redraw();
      } }));
      if (p.open) items.push(details(c, p, cur));
    }
    const known = rest.filter((n) => n.saved);
    const others = rest.filter((n) => !n.saved);
    if (known.length) items.push(st.caption('Known networks'), ...known.flatMap((n) => netRow(c, p, n)));
    if (others.length) items.push(st.caption('Other networks'), ...others.flatMap((n) => netRow(c, p, n)));
    return st.group(items);
  }

  window.IslaParts.stPages.network = (c) => {
    const p = c.state('network', defaults);
    const wired = st.group([st.row({ glyph: 'lan', title: 'Wired', sub: 'Cable unplugged' })]);
    const vpn = st.group([
      st.row({ glyph: 'vpn_off', title: 'VPN', sub: 'NordVPN, off', trailText: 'Open VPN', trail: 'chevron_right', key: 'vpn', onClick: () => c.emit({ type: 'feature', id: 'vpn' }) }),
    ]);
    return st.page([wired, wifiGroup(c, p), vpn]);
  };
})();
