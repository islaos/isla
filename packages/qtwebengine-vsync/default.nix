# Isla's Qt 6: nixpkgs-isla's scope with QtWebEngine patched so web views
# run at the screen's refresh rate instead of 60 fps, and survive a move to
# another window on the threaded render loop, and Qt Quick patched so an
# empty Text does not keep its ancestors walking their subtree on every move
# (each patch's header, docs/qt.md).
# Everything that loads QtWebEngine (Quickshell, the dictionary converter)
# builds against this scope, so one patched copy serves them all.
{ qt6 }:

qt6.overrideScope (
  _: prev: {
    qtdeclarative = prev.qtdeclarative.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./qtdeclarative-text-viewport.patch ];
    });
    qtwebengine = prev.qtwebengine.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [
        ./qtwebengine-vsync.patch
        ./qtwebengine-texture-cleanup.patch
      ];
    });
  }
)
