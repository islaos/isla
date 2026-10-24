// TokenFade: finds the target's color properties, starts the fade and writes every moving color on each clock tick.
#include "tokenfade.h"

#include <QtGui/qcolor.h>

#include <algorithm>

namespace {
// A map value as a color: a color as is, anything else parsed as a Qt
// color string ("#80ffffff" is ARGB). Invalid when it is neither.
QColor toColor(const QVariant &value)
{
    if (value.metaType().id() == QMetaType::QColor)
        return value.value<QColor>();
    return QColor::fromString(value.toString());
}
} // namespace

TokenFade::TokenFade(QObject *parent) : QObject(parent) {}

TokenFade::~TokenFade()
{
    m_job.stop();
}

void TokenFadeClock::updateCurrentTime(int currentTime)
{
    m_fade->advance(m_duration > 0 ? float(currentTime) / float(m_duration) : 1.0f);
}

void TokenFade::setTarget(QObject *target)
{
    if (m_target == target)
        return;
    m_target = target;
    m_slots.clear();
    m_started = false;
    emit targetChanged();
    bind();
}

// The new targets. The first map, or any with no duration, snaps; later
// ones fade from what is on screen now, so a switch mid-fade turns back
// from where it is instead of jumping.
void TokenFade::setTokens(const QVariantMap &tokens)
{
    if (m_started && m_tokens == tokens)
        return;
    m_tokens = tokens;
    emit tokensChanged();
    bind();
}

void TokenFade::setDuration(int duration)
{
    if (m_job.duration() == duration)
        return;
    m_job.setDuration(duration);
    emit durationChanged();
}

// Finds a slot for every name of the map that is a writable color property
// of the target (once per name), then takes the map's colors as targets.
void TokenFade::retarget()
{
    const QMetaObject *meta = m_target->metaObject();
    for (auto it = m_tokens.cbegin(); it != m_tokens.cend(); ++it) {
        const QColor c = toColor(it.value());
        if (!c.isValid())
            continue;
        auto slot = std::find_if(m_slots.begin(), m_slots.end(), [&](const Slot &s) { return s.name == it.key(); });
        if (slot == m_slots.end()) {
            const int index = meta->indexOfProperty(it.key().toLatin1().constData());
            if (index < 0)
                continue;
            const QMetaProperty property = meta->property(index);
            if (!property.isWritable() || property.metaType().id() != QMetaType::QColor)
                continue;
            m_slots.append({it.key(), property});
            slot = m_slots.end() - 1;
        }
        c.getRgbF(&slot->to[0], &slot->to[1], &slot->to[2], &slot->to[3]);
        if (!slot->known) {
            slot->shown = slot->to;
            slot->from = slot->to;
        }
    }
}

void TokenFade::bind()
{
    if (!m_target || m_tokens.isEmpty())
        return;
    m_job.stop();
    retarget();
    if (!m_started || m_job.duration() <= 0) {
        m_started = true;
        advance(1);
        return;
    }
    bool moves = false;
    for (Slot &slot : m_slots) {
        slot.from = slot.shown;
        moves = moves || slot.shown != slot.to;
    }
    if (moves)
        m_job.start();
}

// Every slot at `progress` (0 to 1) of the fade: each channel linear
// between its ends, on an OutCubic curve. The end lands on the targets
// exactly; the clock stops itself there.
void TokenFade::advance(float progress)
{
    if (progress >= 1) {
        for (Slot &slot : m_slots)
            show(slot, slot.to);
        return;
    }
    const float rest = 1 - std::max(progress, 0.0f);
    const float t = 1 - rest * rest * rest;
    for (Slot &slot : m_slots) {
        Rgba mixed;
        for (int k = 0; k < 4; ++k)
            mixed[k] = slot.from[k] + (slot.to[k] - slot.from[k]) * t;
        show(slot, mixed);
    }
}

// Writes a slot's color to the target, only if it moved (or was never
// written).
void TokenFade::show(Slot &slot, const Rgba &rgba)
{
    if (slot.known && slot.shown == rgba)
        return;
    slot.shown = rgba;
    slot.known = true;
    if (m_target)
        slot.property.write(m_target, QColor::fromRgbF(rgba[0], rgba[1], rgba[2], rgba[3]));
}
