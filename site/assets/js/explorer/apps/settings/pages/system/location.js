// Settings, Location (Automatic or a city looked up by name, and today's sunset and sunrise), and the Displays night light group that reads the same place.
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  // Cities the lookup finds: name, region, today's sunset and sunrise.
  const CITIES = [
    ['Porto', 'Porto, Portugal', '18:41', '07:12'],
    ['Porto Alegre', 'Rio Grande do Sul, Brazil', '19:27', '05:58'],
    ['Portland', 'Oregon, United States', '17:52', '07:01'],
    ['Lisbon', 'Lisbon, Portugal', '18:37', '07:05'],
    ['Lyon', 'Auvergne-Rhone-Alpes, France', '17:22', '07:16'],
    ['Kyoto', 'Kyoto, Japan', '16:57', '06:16'],
    ['Valparaiso', 'Valparaiso, Chile', '20:12', '06:44'],
    ['Reykjavik', 'Capital Region, Iceland', '16:58', '09:11'],
    ['Cape Town', 'Western Cape, South Africa', '19:24', '05:46'],
    ['Montreal', 'Quebec, Canada', '16:35', '06:44'],
  ].map(([name, region, sunset, sunrise]) => ({ name, region, sunset, sunrise }));

  const defaults = () => ({ mode: 'auto', place: CITIES[0], query: '', searched: false });

  // SunTimes.qml: sunset on the left, sunrise on the right.
  function sunTimes(place) {
    const el = h('div', 'st-sun', [
      h('span', null, [st.g('map_marker', 'is-dim'), 'Sunset today ', h('b', 'st-num', place.sunset)]),
      h('span', null, ['Sunrise ', h('b', 'st-num', place.sunrise)]),
    ]);
    el.setAttribute('aria-label', 'Sunset today ' + place.sunset + ', sunrise ' + place.sunrise);
    return el;
  }

  function matches(q) {
    const t = q.trim().toLowerCase();
    return t ? CITIES.filter((x) => (x.name + ' ' + x.region).toLowerCase().includes(t)) : [];
  }

  function manual(c, p) {
    const field = st.field({ glyph: 'magnify', label: 'City', placeholder: 'City, then Enter', value: p.query, key: 'city', onEnter: (v) => {
      p.query = v;
      p.searched = true;
      c.redraw();
    } });
    const out = [h('div', 'st-pad', field.el)];
    const found = p.searched ? matches(p.query) : [];
    if (p.searched && !found.length) {
      field.fail(true);
      out.push(st.hint('No city called "' + p.query + '" was found.', 'danger'));
    }
    found.forEach((x, i) => out.push(st.row({ glyph: 'map_marker', tone: 'dim', title: x.name, sub: x.region, compact: true, key: 'city-' + i, onClick: () => {
      p.place = x;
      p.query = '';
      p.searched = false;
      c.toast('Location set to ' + x.name);
      c.redraw();
    } })));
    return out;
  }

  window.IslaParts.stPages.location = (c) => {
    const p = c.state('location', defaults);
    const auto = p.mode === 'auto';
    const text = auto
      ? 'Approximate, from your network: ' + CITIES[0].name + ', Portugal. The weather glance already uses the same place.'
      : p.place !== CITIES[0] ? 'Set to ' + p.place.name + '. Type another city to change it.' : 'Type your city and press Enter.';
    const choice = st.seg('Location', [['auto', 'Automatic'], ['manual', 'Manual']], p.mode, (v) => {
      p.mode = v;
      if (v === 'auto') p.place = CITIES[0];
      c.redraw();
    }, 'loc-mode');
    const items = [st.row({ glyph: 'map_marker', title: 'Location', sub: 'For the weather and the sunset of night light', end: [choice] }), st.hint(text)];
    if (!auto) items.push(...manual(c, p));
    items.push(sunTimes(p.place));
    return st.page([st.group(items)]);
  };

  // control/display/NightGroup.qml: the switch, Warmth (6500 K at the left
  // to 3200 K at the right), the schedule and what it means.
  window.IslaParts.stNight = (c, p) => {
    const place = c.state('location', defaults).place;
    const line = (on) => (on ? 'On until ' + place.sunrise : p.schedule === 'sun' ? 'Turns on at sunset, ' + place.sunset : p.schedule === 'custom' ? 'Turns on at ' + p.from : 'Off');
    const sw = st.switchRow({ glyph: 'sun_thermometer', onTone: 'warning', title: 'Night light', on: p.night, sub: line, key: 'night', onChange: (on) => {
      p.night = on;
      c.redraw();
    } });
    const toK = (v) => Math.round((6500 - (v / 100) * 3300) / 100) * 100;
    const warmth = st.slider({ glyph: 'thermometer', label: 'Warmth', value: Math.round(((6500 - p.warmth) / 3300) * 100), text: (v) => toK(v) + ' K', onInput: (v) => (p.warmth = toK(v)) });
    const opts = [['manual', 'Manual'], ['sun', 'Sunset to sunrise'], ['custom', 'Custom']];
    const sched = st.row({ title: 'Schedule', end: [st.seg('Schedule', opts, p.schedule, (v) => {
      p.schedule = v;
      c.redraw();
    }, 'night-sched')] });
    const items = [sw, warmth.el, sched];
    if (p.schedule === 'manual') items.push(st.hint('Stays as you set it until you turn it off.'));
    if (p.schedule === 'sun') {
      const link = st.button('st-link', 'Change location', () => c.go('location'), 'night-loc');
      items.push(h('p', 'st-hint', ['Sunset ' + place.sunset + ', sunrise ' + place.sunrise + ' in ' + place.name + ', eased over 30 min. ', link]));
    }
    if (p.schedule === 'custom') {
      const time = (label, key) => {
        const f = st.field({ label, value: p[key], key: 'night-' + key, onEnter: (v) => (p[key] = /^\d{1,2}:\d{2}$/.test(v) ? v.padStart(5, '0') : p[key]) });
        return h('span', 'st-time', [h('span', 'st-time-label', label), f.el]);
      };
      items.push(h('div', 'st-times', [time('From', 'from'), time('To', 'to')]));
    }
    return st.group(items, p.night ? 'is-warm' : '');
  };
})();
