# Quickshell with QtWebEngine, for the island's WhatsApp view
# (shell/apps/whatsapp). Upstream builds the app with an empty argv, which
# Chromium aborts on, and creates it before WebEngine can set up its
# shared GL context; the patch fixes both behind `//@ pragma UseWebEngine`.
# flake.nix passes Isla's Qt scope (packages/qtwebengine-vsync) and the
# quickshell built on it, so the wrapper also gains the patched WebEngine's
# QML modules (QtQuick.Pdf among them, for Quick Look) and QtMultimedia's,
# which plays video and audio in Isla Files' Quick Look.
{
  quickshell,
  qt6,
}:

quickshell.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ./quickshell-webengine.patch ];
  buildInputs = old.buildInputs ++ [
    qt6.qtwebengine
    qt6.qtmultimedia
  ];
})
