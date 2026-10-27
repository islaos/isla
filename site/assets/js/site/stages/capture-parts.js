// The Capture stage's words (what each button and action does) and the shot's thumbnail, as IslaSite.capture.
(function () {
  'use strict';

  const LINES = {
    // The notification's actions.
    Edit: "Edit opens the shot in Isla's own editor: draw on it, crop it, pixelate what should stay private.",
    Folder: 'Folder opens Pictures/Screenshots in Isla Files.',
    'Show in Files': 'Show in Files opens Videos/Isla in Isla Files.',
    'Copy path': 'The path of the recording is on the clipboard.',
    // The targets.
    area: 'Area: drag across the screen, or click a window.',
    window: 'Window: click the one to take.',
    region: 'Region: drag the part to record, adjust its handles, then Record.',
    monitor: 'Monitor: Record takes the whole screen.',
    // The screen tools and pick lists.
    annotate: 'Annotate turns the bar into pens, arrows, boxes and text, drawn straight on the screen.',
    text: 'Text from a region: drag over any text and Tesseract reads it, Portuguese and English, onto the clipboard.',
    audio: 'Sound: No sound, Microphone, System audio, or System audio and mic. Isla remembers the pick.',
    options: 'Options: a 3 or 10 second delay, the pointer in or out, and the folder it saves to.',
    record: 'Record: Region or Monitor, with system audio by default.',
  };

  // A copy of the desk, scaled so the picked region covers the 48 px picture.
  function thumbnail(desk, stage, rect) {
    const pic = 48;
    const k = Math.max(pic / rect.w, pic / rect.h);
    const copy = desk.cloneNode(true);
    copy.className = 'thumb';
    copy.style.width = stage.clientWidth + 'px';
    copy.style.height = stage.clientHeight + 'px';
    const tx = -rect.x * k + (pic - rect.w * k) / 2;
    const ty = -rect.y * k + (pic - rect.h * k) / 2;
    copy.style.transform = `translate(${tx}px, ${ty}px) scale(${k})`;
    return copy;
  }

  window.IslaSite.capture = { LINES, thumbnail };
})();
