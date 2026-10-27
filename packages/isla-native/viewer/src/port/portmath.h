// PortMath: ViewPort's pure geometry (the fit zoom, the zoom steps through fit and 100%, zooming at a point, the pan clamp) and its critically damped spring step.
#pragma once

// Units: a zoom is device pixels per source pixel; the port's size is in
// device pixels; a view centre is in source pixels.
namespace PortMath {

struct Center
{
    double x = 0, y = 0;
};

// The zoom that fits a `cw` x `ch` source inside the port less `inset`
// on every side, never above 1 (a small picture shows at 100%).
double fitZoom(double cw, double ch, double pw, double ph, double inset);
// The next zoom from `zoom` by steps of `step` (1.25), up (`in`) or down,
// stopping at fit or 1 when the step would cross them, within [fit, max].
double stepZoom(double zoom, bool in, double fit, double max, double step = 1.25);
// The centre after the zoom goes from `z0` to `z1` so the source point
// under (`px`, `py`), device pixels from the port's centre, stays there.
Center zoomAt(Center c, double z0, double z1, double px, double py);
// The centre clamped: no gap at either edge of an axis where the picture
// is larger than the port, the picture's middle where it is smaller.
Center clamp(Center c, double zoom, double cw, double ch, double pw, double ph);

// One step of `dt` seconds of a critically damped spring with natural
// frequency `omega` (rad/s) from `x` moving at `v` towards `target`.
void springStep(double &x, double &v, double target, double omega, double dt);

} // namespace PortMath
