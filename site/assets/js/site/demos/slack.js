// The Slack stage: Slack in Isla's design (Super+A), a huddle that rings and lives on the pill, and Isla's share picker.
(function () {
  'use strict';

  const { $, now, SAMPLE, stages, stageIsland, onceVisible } = window.IslaSite;
  const stageEl = $('#slack-stage');
  // Each state at the largest scale its width allows, so the pill and the
  // call rows stay full size on a phone and only Slack shrinks.
  const scaleFor = (w) => Math.max(0.2, Math.min(1, (stageEl.clientWidth - 16) / (w + 18)));
  const { island, stage, fit } = stageIsland('isla-slack', 1180, { min: 0.2, fit: scaleFor, onState: () => sync() });
  const openBtn = $('#slack-open');
  const openLabel = $('#slack-open-label');
  const ringBtn = $('#slack-ring');
  const shareBtn = $('#slack-share');
  const status = $('#slack-status');
  const call = { state: '', elapsed: 0, muted: false, video: false };
  let ticking = 0;
  let endTimer = 0;

  const say = (text) => (status.textContent = text);
  const inCall = () => call.state === 'live' || call.state === 'sharing';
  const data = (extra) =>
    Object.assign({}, SAMPLE, { time: now(), onAction: act }, call, extra || {});

  function sync() {
    const open = island.current === 'slack';
    openBtn.setAttribute('aria-pressed', open ? 'true' : 'false');
    openLabel.textContent = open ? 'Close Slack' : 'Open Slack';
    ringBtn.disabled = call.state !== '' && call.state !== 'ended';
    shareBtn.setAttribute('aria-pressed', call.state === 'sharing' ? 'true' : 'false');
  }

  // The rest the pill returns to: the huddle while one runs, else the clock.
  const rest = () => (inCall() ? 'call' : 'compact');
  function showCall() {
    island.define('call', data({ view: 'glance_call' }));
    island.show('call');
  }

  // The clock the call's row and card show, driven from here while it runs.
  function tick() {
    call.elapsed += 1;
    refresh('call');
    refresh('card');
    island.refit('call');
  }
  function startClock() {
    clearTimeout(endTimer);
    clearInterval(ticking);
    ticking = setInterval(tick, 1000);
  }

  function ring() {
    clearTimeout(endTimer);
    Object.assign(call, { state: 'ringing', elapsed: 0, muted: false, video: false });
    showCall();
    say(SAMPLE.huddle.people[0] + ' is calling: a huddle in ' + SAMPLE.huddle.where + '. Answer or Decline on the pill.');
  }
  function answer() {
    call.state = 'live';
    showCall();
    startClock();
    say('In the huddle. It stays at the front of the carousel with its time. Click it for the call card.');
  }
  function end(text) {
    clearInterval(ticking);
    call.state = 'ended';
    call.endedMin = Math.max(1, Math.round(call.elapsed / 60));
    showCall();
    say(text);
    endTimer = setTimeout(() => {
      call.state = '';
      island.show('compact');
    }, 2600);
  }
  function openCard() {
    island.define('card', data({ view: 'card_call' }));
    island.show('card');
    say('The call card: who is in the huddle, the microphone, the camera, Share screen and Leave.');
  }
  function openPicker() {
    if (!inCall()) {
      Object.assign(call, { state: 'live', elapsed: 0 });
      startClock();
    }
    const view = island.define('share', data({ view: 'share_picker' }));
    island.show('share');
    view.focus();
    say("Isla's own picker: a screen, a window or a region. Arrows move, Enter shares, Esc cancels.");
  }
  // The focus leaves a state that goes inert for the stage's own button.
  function refocus() {
    if (island.root.contains(document.activeElement)) shareBtn.focus({ preventScroll: true });
  }
  function refresh(name) {
    const view = island.views[name];
    if (view && view.update) view.update(data());
  }
  function openSlack() {
    island.show('slack');
    say('Slack in Isla. Right-click the message box for spelling suggestions, or anywhere else for the page menu.');
  }

  // What the call's buttons, the card and the picker ask for.
  const ACTIONS = {
    answer,
    decline: () => {
      call.state = '';
      island.show('compact');
      say('Declined. ' + SAMPLE.huddle.people[0] + ' sees you are busy.');
    },
    message: () => {
      call.state = '';
      openSlack();
    },
    mute: () => {
      call.muted = !call.muted;
      refresh('call');
      refresh('card');
      say(call.muted ? 'Microphone muted.' : 'Microphone on.');
    },
    video: () => {
      call.video = !call.video;
      refresh('card');
      say(call.video ? 'Camera on.' : 'Camera off.');
    },
    share: (label) => {
      if (island.current !== 'share') return openPicker();
      call.state = 'sharing';
      showCall();
      refocus();
      say('Sharing ' + label + ' in the huddle. Stop on the pill ends it.');
    },
    stop: () => {
      call.state = 'live';
      showCall();
      say('Stopped sharing. Still in the huddle.');
    },
    cancel: () => {
      island.show(rest());
      refocus();
      say('Cancelled. Nothing is shared.');
    },
    leave: () => end('Left the huddle.'),
    fold: () => island.show('call'),
    card: openCard,
    open: openSlack,
  };
  function act(id, label) {
    if (ACTIONS[id]) ACTIONS[id](label);
  }

  island.define('compact', { minimal: true, time: now() });
  island.define('slack', {
    onEvent: (e) => {
      if (e.type === 'menu') say(e.spelling ? "Isla's menu, with suggestions for the misspelled word." : "Isla's menu, not the browser's.");
      else if (e.type === 'fixed') say('Replaced with "' + e.word + '".');
    },
  });
  // stageIsland's own fit scales for the widest state; this one then
  // rescales the state on screen for its own width.
  const rescale = () => {
    island.refitScale();
    island.settle();
  };
  island.show('compact');
  fit();
  rescale();
  stages.push(rescale);

  // The stage's buttons and the pill: a click on the resting pill opens
  // Slack, on the live huddle the call card; Esc folds the card.
  function wire() {
    openBtn.addEventListener('click', () => {
      if (island.current === 'slack') {
        island.views.slack.closeMenu();
        island.show(rest());
        say('Closed. Slack keeps running, so huddles still ring on the pill.');
      } else openSlack();
    });
    ringBtn.addEventListener('click', ring);
    shareBtn.addEventListener('click', () => (call.state === 'sharing' ? act('stop') : openPicker()));
    island.body.addEventListener('click', (e) => {
      if (e.target.closest('button')) return;
      if (island.current === 'compact') openSlack();
      else if (island.current === 'call' && inCall()) openCard();
    });
    island.body.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && island.current === 'card') {
        island.show('call');
        shareBtn.focus({ preventScroll: true });
      }
    });
  }
  wire();
  onceVisible(stage, () => setTimeout(() => island.current === 'compact' && openSlack(), 500));
})();
