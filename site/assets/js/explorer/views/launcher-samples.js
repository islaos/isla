// Explorer demos: the launcher's sample data, the few sums its calculator answers, a short emoji list and the clipboard's copies.
(function () {
  'use strict';

  // The sums this demo answers (Isla asks qalc): the query without spaces.
  const SUMS = { '12*7': '84', '2^10': '1024', '15%of80': '12', '42kminmi': '26.10 mi', '3hoursinmin': '180 min' };

  // A short sample of the emoji list, with their Unicode names.
  const EMOJI = (
    '\u{1F600} grinning face|\u{1F602} face with tears of joy|\u{1F60A} smiling face with smiling eyes|\u{1F60D} smiling face with heart-eyes|' +
    '\u{1F60E} smiling face with sunglasses|\u{1F914} thinking face|\u{1F644} face with rolling eyes|\u{1F62D} loudly crying face|\u{1F44B} waving hand|' +
    '\u{1F44D} thumbs up|\u{1F44F} clapping hands|\u{1F64F} folded hands|\u{1F4AA} flexed biceps|\u{1F440} eyes|\u2764\uFE0F red heart|\u{1F525} fire|' +
    '\u2728 sparkles|\u{1F389} party popper|\u{1F680} rocket|\u{1F4A1} light bulb|\u2705 check mark button|\u274C cross mark|\u26A0\uFE0F warning|' +
    '\u2615 hot beverage|\u{1F355} pizza|\u{1F308} rainbow|\u2600\uFE0F sun|\u{1F319} crescent moon|\u2744\uFE0F snowflake|\u{1F3B5} musical note'
  )
    .split('|')
    .map((s) => [s.slice(0, s.indexOf(' ')), s.slice(s.indexOf(' ') + 1)]);

  const CLIP_LIST = [
    { kind: 'text', title: 'Travessa do Vento 14, Lumeira', at: 190, pinned: true },
    { kind: 'text', title: 'Lunch moved to 13:00, same place', at: 2 },
    { kind: 'link', title: 'https://casa-alta.example/menu', at: 6 },
    { kind: 'image', title: 'Image, 1280 x 720 PNG', at: 9 },
    { kind: 'code', title: 'nix flake update --commit-lock-file', at: 24 },
    { kind: 'colour', title: '#2B82D9', at: 75 },
  ];
  window.IslaExplorer.launcherSamples = { SUMS, EMOJI, CLIP_LIST };
})();
