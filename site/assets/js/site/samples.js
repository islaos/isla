// Shared sample data for the glance, notification, calendar, lyrics and call demos.
// Invented people, events, songs and lyrics only: nobody and nothing here is
// real. Plain literals, data rather than code; a demo that changes a value
// copies it first.
'use strict';

Object.assign(window.IslaSite, {
  SAMPLE: {
    // The next event the Calendar glance and the expanded pill show.
    next: { time: '14:00', end: '14:45', title: 'Design review', where: 'Google Meet', people: 6, accepted: 4 },

    // The Calendar card: today and tomorrow, two accounts (work and personal).
    agenda: {
      today: [
        { time: '09:30', end: '09:45', title: 'Standup', account: 'work', done: true },
        { time: '14:00', end: '14:45', title: 'Design review', account: 'work', meet: true },
        { time: '16:30', end: '17:00', title: '1:1 with Noor', account: 'work', meet: true },
        { time: '19:00', end: '20:30', title: 'Climbing', account: 'personal', place: 'North Wall gym' },
      ],
      tomorrow: [
        { time: '10:00', end: '11:00', title: 'Sprint planning', account: 'work', meet: true },
        { time: '20:00', end: '22:00', title: 'Dinner with Lia', account: 'personal', place: 'Casa Verde' },
      ],
    },
    accounts: [
      { id: 'work', label: 'Work', tone: '#62a0ea' },
      { id: 'personal', label: 'Personal', tone: '#f6a33a' },
    ],

    // The Timer glance: a 5 min tea timer, running.
    timer: { label: 'Tea', total: 300, left: 252 },

    // The Weather glance and card.
    weather: {
      temp: '21°',
      icon: 'partly_cloudy',
      condition: 'Partly cloudy',
      rain: 'Rain from 17:00',
      hours: [
        { time: '14:00', icon: 'partly_cloudy', temp: '21°' },
        { time: '15:00', icon: 'sunny', temp: '22°' },
        { time: '16:00', icon: 'cloudy', temp: '21°' },
        { time: '17:00', icon: 'rainy', temp: '19°' },
        { time: '18:00', icon: 'rainy', temp: '18°' },
        { time: '19:00', icon: 'night', temp: '17°' },
      ],
    },

    // A made-up song with made-up synced lyrics (seconds from the start).
    song: {
      track: { title: 'Harbour Lights', artist: 'Tidewater', tone: '#1f4f6a', pos: 64, len: 241 },
      lines: [
        { at: 52, text: 'The tide comes in and takes the sand' },
        { at: 56, text: 'I keep the lights on where you land' },
        { at: 61, text: 'Every boat is coming home' },
        { at: 65, text: 'Every wave a little slower' },
        { at: 70, text: 'Hold the line and let it go' },
        { at: 74, text: 'Harbour lights, still burning low' },
        { at: 79, text: 'Count the bells from shore to shore' },
        { at: 83, text: 'I was here the night before' },
      ],
    },

    // Messages that arrive as notifications and take a reply.
    messages: [
      { app: 'whatsapp', from: 'Marina', where: 'WhatsApp', text: 'Are we still on for Thursday at 7?', tone: '#2f6150' },
      { app: 'slack', from: 'Jonas', where: '#release', text: 'The 2.4 build passed on staging. Can you promote it before 18:00?', tone: '#36c5f0' },
      { app: 'slack', from: 'Priya', where: '#design', text: 'Huddle in five? I want to show the new onboarding.', tone: '#c061cb' },
    ],

    // A Slack huddle: who is in it and where.
    huddle: { where: '#design', people: ['Priya', 'Jonas', 'Noor'], tones: ['#c061cb', '#62a0ea', '#e5a50a'] },
  },
});
