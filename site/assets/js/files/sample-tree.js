// Sample tree: the sample files of Home, the two drives and the clock for new ones.
(function () {
  'use strict';

  const { kindOf, KB, MB } = window.IslaFiles;

  // A small file system: Home, two drives and the Trash, shared by the
  // Desk and the picker the way both share isla-files in the shell.
  let clock = 1000;
  const tick = () => ++clock;
  const F = (name, size, when, t, extra) => Object.assign({ name, kind: kindOf(name), size, when, t }, extra || {});
  const D = (name, kids, extra) => Object.assign({ name, kind: 'folder', dir: true, kids, when: 'Sep 30', t: 0 }, extra || {});

  function apartment() {
    return D(
      'Apartment',
      [
        D('Floor plans', [
          F('ground_floor.png', 840 * KB, 'Sep 21', 40, { scene: 'plan' }),
          F('first_floor.png', 790 * KB, 'Sep 21', 39, { scene: 'plan' }),
          F('measurements.txt', 1 * KB, 'Sep 21', 38, {
            lines: [
              'Living room 4.2 x 3.6 m',
              'Bedroom 3.4 x 3.1 m',
              'Kitchen 2.8 x 2.4 m, window 1.2 m wide',
              'Hall 1.1 m wide, enough for the sofa',
            ],
          }),
        ], { when: 'Sep 21', t: 41 }),
        F('lease_2026.pdf', 412 * KB, 'Today 09:14', 120, { pages: 3 }),
        F('kitchen_before.jpg', 2.4 * MB, 'Yesterday', 110, { scene: 'kitchen', dims: '4032 x 3024' }),
        F('walkthrough.mp4', 48.2 * MB, 'Yesterday', 109, { scene: 'hall', dur: '0:24', secs: 24 }),
        F('notes_for_landlord.txt', 2 * KB, 'Sep 30', 90, {
          lines: [
            'Questions for the landlord',
            '',
            '- Is the deposit returned within 30 days of moving out?',
            '- The lease says small pets are fine. Does that include a cat?',
            '- Who fixes the extractor fan in the kitchen?',
            '- Can we paint the bedroom? Samples are in paint_samples.png.',
            '- Meter readings on move-in day: water 0412, power 18877.',
          ],
        }),
        F('receipts_september.zip', 4.8 * MB, 'Sep 30', 89),
        F('inventory_checklist.ods', 38 * KB, 'Sep 29', 80),
        F('paint_samples.png', 1.1 * MB, 'Sep 27', 70, { scene: 'paint', dims: '2400 x 1600' }),
        F('utilities_setup.pdf', 96 * KB, 'Sep 24', 60, { pages: 2 }),
        F('moving_budget.ods', 21 * KB, 'Sep 22', 50),
      ],
      { when: 'Today 09:14', t: 120 }
    );
  }
  function lisbon() {
    return D(
      'Lisbon weekend',
      [
        F('miradouro_sunset.jpg', 3.1 * MB, 'Aug 17', 30, { scene: 'sea', dims: '4032 x 3024' }),
        F('river_ferry.mp4', 31.4 * MB, 'Aug 17', 29, { scene: 'ferry', dur: '0:18', secs: 18 }),
        F('azulejos_detail.jpg', 2.7 * MB, 'Aug 16', 28, { scene: 'tiles', dims: '3024 x 3024' }),
        F('tram_28.jpg', 2.9 * MB, 'Aug 16', 27, { scene: 'tram', dims: '3024 x 4032' }),
        F('night_bairro.jpg', 3.4 * MB, 'Aug 16', 26, { scene: 'night', dims: '4032 x 3024' }),
        F('estrela_garden.jpg', 2.2 * MB, 'Aug 15', 25, { scene: 'garden', dims: '4032 x 3024' }),
      ],
      { when: 'Aug 17', t: 30 }
    );
  }
  function documents() {
    return D('Documents', [
      apartment(),
      D('Taxes 2025', [
        F('return_summary.pdf', 1.4 * MB, 'Sep 30', 88, { pages: 4 }),
        F('deductions.ods', 54 * KB, 'Sep 29', 79),
        F('donations_2025.ods', 18 * KB, 'Sep 12', 20),
      ], { when: 'Sep 30', t: 88 }),
      D('Work', [
        F('reference_letter.pdf', 188 * KB, 'Today 07:45', 116, { pages: 1 }),
        F('payslip_september.pdf', 95 * KB, 'Sep 30', 87, { pages: 1 }),
        F('contract_2026.odt', 64 * KB, 'Sep 2', 10),
      ], { when: 'Today 07:45', t: 116 }),
      F('recipes.md', 3 * KB, 'Sep 8', 15, {
        lines: ['# Weeknight', '- Lemon pasta with peas', '- Chickpea curry, double the ginger', '- Shakshuka for two'],
      }),
    ], { when: 'Today 09:14', t: 120 });
  }
  function home() {
    return D('Home', [
      D('Desktop', [
        F('inventory_checklist.ods', 41 * KB, 'Today 08:10', 118),
        F('todo.txt', 1 * KB, 'Today 08:02', 117, {
          lines: ['Book the van for Saturday', 'Cancel the old internet contract', 'Ask about the pets clause before signing', 'Return the drill to Theo'],
        }),
      ], { when: 'Today 08:10', t: 118 }),
      documents(),
      D('Downloads', [
        F('deposit_receipt.pdf', 142 * KB, 'Today 08:31', 119, { pages: 1 }),
        F('boarding_pass.pdf', 210 * KB, 'Sep 28', 75, { pages: 1 }),
        F('wallpaper_dunes.jpg', 2.2 * MB, 'Sep 26', 65, { scene: 'sea', dims: '3840 x 2160' }),
        F('dataset_sample.csv', 1.1 * MB, 'Sep 19', 35, { lines: ['city,trips,minutes', 'Lisbon,412,18.4', 'Porto,233,21.0', 'Braga,96,16.2'] }),
        F('font-pack.zip', 14.6 * MB, 'Sep 13', 22),
      ], { when: 'Today 08:31', t: 119 }),
      D('Music', [
        F('voice_memo_0930.m4a', 4.4 * MB, 'Sep 30', 86, { dur: '2:41', secs: 161 }),
        F('rehearsal_take3.flac', 38.2 * MB, 'Sep 18', 33, { dur: '4:05', secs: 245 }),
      ], { when: 'Sep 30', t: 86 }),
      D('Pictures', [
        D('Screenshots', [
          F('Screenshot 2026-10-04 21-14.png', 412 * KB, 'Yesterday', 108, { scene: 'shot', dims: '2560 x 1440' }),
          F('Screenshot 2026-10-02 10-03.png', 380 * KB, 'Oct 2', 95, { scene: 'shot', dims: '2560 x 1440' }),
        ], { when: 'Yesterday', t: 108 }),
        lisbon(),
        F('wallpaper_peaks.jpg', 3.8 * MB, 'Sep 3', 12, { scene: 'peaks', dims: '3840 x 2160' }),
      ], { when: 'Yesterday', t: 108 }),
      D('Videos', [
        F('birthday_toast.mp4', 62.1 * MB, 'Sep 14', 23, { scene: 'toast', dur: '0:41', secs: 41 }),
        F('timelapse_clouds.mp4', 120.5 * MB, 'Sep 3', 11, { scene: 'peaks', dur: '0:30', secs: 30 }),
      ], { when: 'Sep 14', t: 23 }),
    ]);
  }
  function drives() {
    const usb = D('USB drive', [
      F('slides_final.pdf', 6.2 * MB, 'Sep 25', 64, { pages: 12 }),
      D('photos_backup', [F('IMG_0412.jpg', 3.1 * MB, 'Jul 2', 5, { scene: 'garden', dims: '4032 x 3024' })], { when: 'Jul 2', t: 5 }),
      F('installer.iso', 2.9 * 1073741824, 'Aug 30', 8),
    ], { usage: [41, 64] });
    const backup = D('Backup disk', [
      D('Backups', [F('home-2026-09-28.tar.zst', 18.4 * 1073741824, 'Sep 28', 74)], { when: 'Sep 28', t: 74 }),
      D('Photos 2024', [F('IMG_2024_0101.jpg', 2.8 * MB, 'Jan 1', 1, { scene: 'night', dims: '4032 x 3024' })], { when: 'Jan 1', t: 1 }),
    ], { usage: [1210, 2000] });
    return { usb, backup };
  }
  function makeTree() {
    const { usb, backup } = drives();
    return { home: home(), usb, backup };
  }

  Object.assign(window.IslaFiles, { F, D, makeTree, tick });
})();
