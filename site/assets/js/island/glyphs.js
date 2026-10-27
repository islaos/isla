// Opens the island's namespaces, its view and glance registries, and holds the glyph table its icons come from.
/*
 * Isla, recreated for the web. The shape and its states follow Isla's QML
 * views: the same damped spring solved in closed form against the real
 * frame time, the same response and damping pairs for growing and tucking
 * back in, and the same reveal (outgoing content blurs out fast, incoming
 * content waits, then sharpens from a slight shrink). Classic scripts on
 * purpose so the page opens from file://.
 *
 * `window.Isla` is the public API the page and Isla Files use;
 * `window.IslaParts` carries the helpers the island's own scripts share,
 * and `Isla.Glances` the glance kinds (row, card, bubble, quick actions).
 * assets/fonts/subset.sh reads the glyph codes from this file.
 * index.html loads these scripts in dependency order: this file first,
 * the views and glances, then island.js and what needs the Island class.
 */
(function () {
  'use strict';

  window.Isla = { Views: {}, Glances: {} };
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
    // Glances, notifications, calendar, calls and themes (the shell's glyphs
    // for the same things, nf-md code points).
    timer: '\u{F13AB}', timer_outline: '\u{F051B}', timer_sand: '\u{F051F}', alarm: '\u{F0020}',
    clock_outline: '\u{F0150}', bell_ring: '\u{F009E}', bell_off: '\u{F009B}', sunny: '\u{F0599}',
    rainy: '\u{F0597}', night: '\u{F0594}', umbrella: '\u{F054A}', water_percent: '\u{F058E}',
    calendar_today: '\u{F00F6}', calendar_clock: '\u{F00F0}', calendar_month: '\u{F0E18}',
    map_marker: '\u{F034E}', video_outline: '\u{F0BDC}', microphone_off: '\u{F036D}', phone: '\u{F03F2}',
    phone_hangup: '\u{F03F5}', headphones: '\u{F02CB}', headset: '\u{F02CE}', monitor_share: '\u{F1483}',
    stop: '\u{F04DB}', restart: '\u{F0709}', refresh: '\u{F0450}', pin: '\u{F0403}', pencil: '\u{F03EB}',
    eye_off: '\u{F0209}', reply: '\u{F045A}', check_circle: '\u{F05E0}', account_multiple: '\u{F000E}',
    chevron_up: '\u{F0143}', sleep: '\u{F04B2}', swap: '\u{F04E1}', arrow_expand: '\u{F0616}',
    clear_all: '\u{F039F}', island: '\u{F104F}',
    theme_light_dark: '\u{F050E}', format_size: '\u{F027F}', spellcheck: '\u{F04C6}', google: '\u{F02AD}',
    gesture_swipe: '\u{F0ABF}', gesture_tap_hold: '\u{F0D77}', gesture_swipe_down: '\u{F073D}',
    cursor_click: '\u{F0CFD}', speedometer: '\u{F04C5}', format_quote: '\u{F0757}', code_json: '\u{F0626}',
    play_circle: '\u{F040C}', lightning: '\u{F140B}', mic: '\u{F0370}',
    clock_alert: '\u{F0955}', briefcase: '\u{F0814}', account: '\u{F0013}',
    undo: '\u{F054C}', redo: '\u{F044E}', cut: '\u{F0190}', paste: '\u{F0192}', paste_plain: '\u{F0A38}',
    select_all: '\u{F0486}', selection_drag: '\u{F0A6D}', pound: '\u{F0423}', at: '\u{F0065}', lock: '\u{F033E}',
    video_off: '\u{F0568}', check_bold: '\u{F0E1E}', format_text: '\u{F0284}', forum: '\u{F028C}',
    bookmark_outline: '\u{F00C3}', square_edit: '\u{F090C}',
    // The Control center, Capture, wallpapers and the rest of the shell.
    record_circle: '\u{F0EC3}', pen: '\u{F03EA}', eyedropper: '\u{F020A}', text_recognition: '\u{F113D}',
    gamepad: '\u{F0297}', coffee: '\u{F0176}', wifi_off: '\u{F05AA}', bluetooth_off: '\u{F00B2}',
    vpn_on: '\u{F0565}', vpn_off: '\u{F099C}', tune: '\u{F062E}', translate: '\u{F05CA}',
    brightness: '\u{F00DF}', sun_thermometer: '\u{F18D7}', motion_play: '\u{F158F}',
    window_maximize: '\u{F05AF}', filmstrip: '\u{F0230}', steam: '\u{F04D3}', shield_lock: '\u{F099D}',
    clipboard: '\u{F014D}', calculator: '\u{F00EC}', cpu: '\u{F0EE0}', pixelate: '\u{F00B5}', crop: '\u{F019E}',
    balanced: '\u{F05D1}',
  };
})();
