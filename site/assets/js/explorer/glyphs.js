// The explorer's own glyphs, added to the island's table (Isla.G) when the explorer loads: its Settings, Mail, Calendar and desk icons.
// assets/fonts/subset.sh reads the codes from this file too.
(function () {
  'use strict';

  Object.assign(window.Isla.G, {
    // The Settings app (explorer/apps/settings/).
    information: '\u{F02FD}', lan: '\u{F0317}', wifi_1: '\u{F091F}', wifi_2: '\u{F0922}', wifi_3: '\u{F0925}',
    wifi_4: '\u{F0928}', thermometer: '\u{F050F}', leaf: '\u{F032A}', mouse: '\u{F037D}', cellphone: '\u{F011C}',
    laptop: '\u{F0322}', app_cog: '\u{F0675}', monitor_off: '\u{F0D90}', logout: '\u{F0343}', power_sleep: '\u{F0904}',
    compass_outline: '\u{F018C}',
    // Mail and Calendar (explorer/apps/mail/, explorer/apps/calendar/).
    email: '\u{F01EE}', email_outline: '\u{F01F0}', email_unread: '\u{F0B92}', inbox: '\u{F0687}', star: '\u{F04CE}',
    star_outline: '\u{F04D2}', important: '\u{F0ACE}', send_outline: '\u{F1165}', spam: '\u{F0CE6}',
    delete_outline: '\u{F09E7}', archive: '\u{F125A}', label_outline: '\u{F0316}', tag_outline: '\u{F04FC}',
    social: '\u{F000F}', forum_outline: '\u{F0822}', reply_all: '\u{F045B}', share: '\u{F0496}', alert_circle: '\u{F05D6}',
    sync: '\u{F04E6}', check_circle_outline: '\u{F05E1}', map_marker_outline: '\u{F07D9}', target: '\u{F04FE}',
    calendar_blank: '\u{F00EE}', calendar_plus: '\u{F00F3}', calendar_alert: '\u{F0A31}', calendar_account: '\u{F0ED7}',
    door: '\u{F081A}', text_long: '\u{F09AA}', pencil_outline: '\u{F0CB6}', close_circle: '\u{F015A}', help_circle: '\u{F0625}',
    file_outline: '\u{F0224}',
    // The desk (explorer/desk/, explorer/shell/): Simulate's low battery.
    battery_alert: '\u{F0083}',
  });
})();
