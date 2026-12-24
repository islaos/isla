// Run inside a Storybook story before a screenshot: clears the painted desk and the story's
// caption and timeline, so only the island is left to be cut out by shots.sh.
(() => {
  'use strict';
  const style = document.createElement('style');
  style.textContent =
    'html,body,#storybook-root,#storybook-root>div,#storybook-root>div>div{background:transparent!important}' +
    'p[style*="font-size: 12px"][style*="inkDim"]{visibility:hidden}';
  document.head.append(style);
  const frame = document.querySelector('#storybook-root>div');
  if (frame.children.length > 1) frame.lastElementChild.style.display = 'none';
  for (const el of document.querySelectorAll('#storybook-root div')) {
    const box = el.getBoundingClientRect();
    if (box.width >= 750 && box.height >= 300) el.style.background = 'transparent';
  }
  return 'ok';
})();
