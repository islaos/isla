# Quickshell with QtWebEngine, for the island's WhatsApp view
# (shell/apps/whatsapp). Upstream builds the app with an empty argv, which
# Chromium aborts on, and creates it before WebEngine can set up its
# shared GL context; the patch fixes both behind `//@ pragma UseWebEngine`.
# Behind the same pragma it adds a drag guard (src/launch/webdragguard.cpp):
# QtWebEngine blocks the GUI thread on every drag move over a web view
# until the page's renderer answers, so a busy or hung page froze the whole
# shell for 3 s per pointer motion; a view that takes over 250 ms to answer
# gets no more moves until the drag leaves it (docs/qt.md, drags).
# flake.nix passes Isla's Qt scope (packages/qtwebengine-vsync) and the
# quickshell built on it, so the wrapper also gains the patched WebEngine's
# QML modules (QtQuick.Pdf among them, for Quick Look) and QtMultimedia's,
# which plays video and audio in Isla Files' Quick Look. Isla.Motion
# (packages/isla-motion, the springs' engine) joins the same way: a build
# input's QML directory lands on the wrapper's import path.
{
  quickshell,
  qt6,
  isla-motion,
}:

quickshell.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ./quickshell-webengine.patch ];
  buildInputs = old.buildInputs ++ [
    qt6.qtwebengine
    qt6.qtmultimedia
    isla-motion
  ];
})
