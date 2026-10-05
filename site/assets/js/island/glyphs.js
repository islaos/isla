// Opens the island's namespaces and view registry, and holds the glyph table its icons come from.
/*
 * Isla, recreated for the web. The shape and its states follow Isla's QML
 * views: the same damped spring solved in closed form against the real
 * frame time, the same response and damping pairs for growing and tucking
 * back in, and the same reveal (outgoing content blurs out fast, incoming
 * content waits, then sharpens from a slight shrink). Classic scripts on
 * purpose so the page opens from file://.
 *
 * `window.Isla` is the public API the page, Isla Files and the artwork use;
 * `window.IslaParts` carries the helpers the island's own scripts share.
 * assets/fonts/subset.sh reads the glyph codes from this file.
 * index.html and art/src/*.html load these scripts in dependency order:
 * this file first, island.js last.
 */
(function () {
  'use strict';

  window.Isla = { Views: {} };
  window.IslaParts = {};

  window.Isla.G = {
    wifi: '\u{F05A9}', volume_high: '\u{F057E}', volume_medium: '\u{F0580}', volume_low: '\u{F057F}',
    volume_off: '\u{F0581}', bluetooth: '\u{F00AF}', bluetooth_connect: '\u{F00B1}', magnify: '\u{F0349}',
    cog: '\u{F0493}', power: '\u{F0425}', enter: '\u{F0311}', tray: '\u{F01D8}', play: '\u{F040A}',
    pause: '\u{F03E4}', next: '\u{F04AD}', previous: '\u{F04AE}', music: '\u{F075A}', note: '\u{F0387}',
    bell: '\u{F009A}', bell_outline: '\u{F009C}', close: '\u{F0156}', cloudy: '\u{F0590}',
    partly_cloudy: '\u{F0595}', shuffle: '\u{F049D}', repeat: '\u{F0456}', heart: '\u{F02D1}',
    heart_outline: '\u{F02D5}', playlist: '\u{F0CB8}', speaker: '\u{F04C3}', monitor: '\u{F0379}',
    menu: '\u{F035C}', send: '\u{F048A}', emoticon: '\u{F01F2}', paperclip: '\u{F03E2}',
    microphone: '\u{F036C}', check_all: '\u{F012D}', calendar: '\u{F00ED}',
    message: '\u{F0369}', spotify: '\u{F04C7}', whatsapp: '\u{F05A3}', group: '\u{F0849}', plus: '\u{F0415}',
    window: '\u{F10AC}', console: '\u{F018D}', folder: '\u{F024B}', chrome: '\u{F02AF}',
    document: '\u{F0219}', palette: '\u{F03D8}', chart: '\u{F012A}', slack: '\u{F04B1}',
    tools: '\u{F1323}', package: '\u{F03D6}', nix: '\u{F1105}', snowflake: '\u{F0717}',
    tray_full: '\u{F1296}', up: '\u{F005D}', down: '\u{F0045}', check: '\u{F012C}',
    keyboard: '\u{F030C}', chevron_left: '\u{F0141}', chevron_right: '\u{F0142}', radio: '\u{F09DE}',
    collapse: '\u{F084C}', video: '\u{F0567}', dots: '\u{F01D9}', chat_plus: '\u{F1412}',
    chevron_down: '\u{F0140}',
    // Isla Files (files/FileIcons.qml): file kinds, places and actions.
    f_image: '\u{F021F}', f_video: '\u{F022B}', f_audio: '\u{F0223}', f_pdf: '\u{F0226}', f_text: '\u{F09EE}',
    f_archive: '\u{F05C4}', f_doc: '\u{F022C}', f_sheet: '\u{F021B}', f_other: '\u{F0214}',
    home: '\u{F02DC}', recent: '\u{F0150}', desktop: '\u{F07C0}', downloads: '\u{F01DA}', pictures: '\u{F02E9}',
    screenshots: '\u{F0E51}', videos: '\u{F0FCE}', trash: '\u{F0A7A}', usb: '\u{F129E}', drive: '\u{F02CA}',
    scanner: '\u{F06AB}', back: '\u{F004D}', forward: '\u{F0054}', list: '\u{F0572}', grid: '\u{F0570}',
    copy: '\u{F018F}', rename: '\u{F03EB}', open: '\u{F03CC}', link: '\u{F0339}', eject: '\u{F01EA}',
    printer: '\u{F042A}', filter: '\u{F0236}', folder_open: '\u{F0770}', minus: '\u{F0374}', move: '\u{F0252}',
    eye: '\u{F0208}',
  };
})();
