// Discord's invented messages, one thread per channel or direct message, keyed 'server/channel'.
(function () {
  'use strict';

  window.IslaParts.dc.THREADS = {
    'tidepool/announcements': [{ who: 'rafa', time: 'Yesterday at 18:02', text: 'Build 0.14 is out for playtesters: the tide level, the new jump and a lot of fixed ledges.' }],
    'tidepool/general': [
      { who: 'june', time: 'Today at 09:14', text: 'Morning! The lighthouse tiles are in the art folder, I would love a second pair of eyes on the night palette.' },
      { who: 'kenji', time: 'Today at 09:31', text: 'They look great. The fog layer reads much better now.' },
      { who: 'kenji', time: 'Today at 09:32', text: 'Playtest at 20:00 in the Lounge, same as last week.' },
      { who: 'mira', time: 'Today at 10:05', text: 'I will bring the controller list. Who still needs a key for 0.14?' },
    ],
    'tidepool/art-feedback': [{ who: 'june', time: 'Today at 08:50', text: 'Three takes on the crab boss idle. I lean to the second, it breathes more.' }],
    'tidepool/playtest-bugs': [
      { who: 'rafa', time: 'Today at 11:20', text: 'Build 0.14: the camera snaps when you leave the boat on level 2.' },
      { who: 'kenji', time: 'Today at 11:42', text: 'Seen it too. Only with a controller, the keyboard is fine.' },
    ],
    'synth/welcome': [{ who: 'ola', time: 'Monday at 19:40', text: 'Welcome to the club. Post your rack and one patch you are proud of.' }],
    'synth/patches': [
      { who: 'june', time: 'Today at 07:58', text: 'A slow pad from two detuned saws through the low pass gate. Sounds like rain on a tin roof.' },
      { who: 'ola', time: 'Today at 08:12', text: 'Try clocking the gate from the random source, it gets even better.' },
    ],
    'synth/gear-swap': [{ who: 'ola', time: 'Yesterday at 21:16', text: 'Lending a spring reverb for the weekend, ask before Friday.' }],
    'home/mira': [
      { who: 'mira', time: 'Yesterday at 22:10', text: 'Thanks for the notes on the boss fight, they helped a lot.' },
      { who: 'sam', time: 'Yesterday at 22:14', text: 'Anytime. The second phase is so much fairer now.' },
    ],
    'home/synth-swap': [
      { who: 'june', time: 'Today at 08:40', text: 'Saturday at the community hall, doors at 14:00.' },
      { who: 'ola', time: 'Today at 08:44', text: 'I will bring the long table and the power strips.' },
    ],
    'home/kenji': [{ who: 'kenji', time: 'Monday at 17:05', text: 'Sent you the save file with the broken ledge.' }],
    'home/tess': [{ who: 'tess', time: 'Last week', text: 'Good luck with the launch!' }],
  };
})();
