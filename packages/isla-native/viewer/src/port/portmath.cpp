// PortMath: fit, steps, zoom at a point, clamp, and the spring's closed form.
#include "portmath.h"

#include <algorithm>
#include <cmath>

namespace {

// Zooms this close are the same (fit and 100% snap through float noise).
constexpr double kSame = 1e-6;

double clampAxis(double c, double zoom, double content, double port)
{
    const double half = port / (2 * zoom);
    if (content * zoom <= port)
        return content / 2;
    return std::clamp(c, half, content - half);
}

} // namespace

namespace PortMath {

double fitZoom(double cw, double ch, double pw, double ph, double inset)
{
    if (cw <= 0 || ch <= 0)
        return 1;
    const double w = std::max(1.0, pw - 2 * inset);
    const double h = std::max(1.0, ph - 2 * inset);
    return std::min(1.0, std::min(w / cw, h / ch));
}

double stepZoom(double zoom, bool in, double fit, double max, double step)
{
    const double lo = std::min(fit, max);
    double next = in ? zoom * step : zoom / step;
    for (const double stop : {fit, 1.0}) {
        const bool crosses
            = in ? zoom < stop - kSame && next > stop + kSame : zoom > stop + kSame && next < stop - kSame;
        if (crosses)
            next = stop;
    }
    return std::clamp(next, lo, max);
}

Center zoomAt(Center c, double z0, double z1, double px, double py)
{
    if (z0 <= 0 || z1 <= 0)
        return c;
    // The source point under the pointer, kept under it at the new zoom.
    const double sx = c.x + px / z0;
    const double sy = c.y + py / z0;
    return Center{sx - px / z1, sy - py / z1};
}

Center clamp(Center c, double zoom, double cw, double ch, double pw, double ph)
{
    if (zoom <= 0)
        return Center{cw / 2, ch / 2};
    return Center{clampAxis(c.x, zoom, cw, pw), clampAxis(c.y, zoom, ch, ph)};
}

void springStep(double &x, double &v, double target, double omega, double dt)
{
    const double d0 = x - target;
    const double k = v + omega * d0;
    const double e = std::exp(-omega * dt);
    x = target + (d0 + k * dt) * e;
    v = (k - omega * (d0 + k * dt)) * e;
}

} // namespace PortMath
