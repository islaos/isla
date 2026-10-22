# Isla's Qt 6: nixpkgs-isla's scope with QtWebEngine patched so web views
# run at the screen's refresh rate instead of 60 fps, and survive a move to
# another window on the threaded render loop (each patch's header).
# Everything that loads QtWebEngine (Quickshell, the dictionary converter)
# builds against this scope, so one patched copy serves them all.
{ qt6 }:

qt6.overrideScope (
  _: prev: {
    qtwebengine = prev.qtwebengine.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [
        ./qtwebengine-vsync.patch
        ./qtwebengine-texture-cleanup.patch
      ];
    });
  }
)
