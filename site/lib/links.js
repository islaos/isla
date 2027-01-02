// The GitHub addresses the templates use. The releases page reports a bug with the ISO's own form.
'use strict';

const repo = 'https://github.com/islaos/isla';
const BUG_FORMS = { 'pages/releases': '?template=bug_islaos.yml' };

const links = (page) => ({
  'url.repo': repo,
  'url.releases': `${repo}/releases`,
  'url.sponsor': 'https://github.com/sponsors/alysnnix',
  'url.bug': `${repo}/issues/new${BUG_FORMS[page] ?? '/choose'}`,
});

module.exports = { links };
