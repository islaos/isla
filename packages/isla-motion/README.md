# isla-motion

The C++ spring that moves the shell's animations.

It is the `Isla.Motion` QML module. `NativeSpring` solves a damped spring in closed form, so no JavaScript runs per frame. It steps on Qt's animation clock, or once per frame of one window when given its `window`.

- Its QML face: [`shell/ui/Spring.qml`](../../shell/ui/Spring.qml)
- Why a spring takes a window: [`docs/qt.md`](../../docs/qt.md), "The animation driver"

<!-- pages:start -->

## Files

- `default.nix`: isla-motion: the Isla.Motion QML module, the C++ engine of shell/ui/Spring.qml.
- `src/spring.cpp`: NativeSpring: the closed form solution, the settle test and the per tick or per frame driving.
- `src/spring.h`: NativeSpring: the damped spring behind shell/ui/Spring.qml, stepped in C++ on Qt's animation clock.

<!-- pages:end -->
