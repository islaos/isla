// TokenFade: crossfades a map of named colors onto an object's color properties in C++, on Qt's animation clock.
#pragma once

#include <QtCore/qabstractanimation.h>
#include <QtCore/qlist.h>
#include <QtCore/qmetaobject.h>
#include <QtCore/qobject.h>
#include <QtCore/qpointer.h>
#include <QtCore/qvariantmap.h>
#include <QtQml/qqml.h>

#include <array>

class TokenFade;

// One fade: an animation of `duration` ms whose every update is one tick of
// Qt's animation clock (QUnifiedTimer), the one every QML animation runs on.
class TokenFadeClock : public QAbstractAnimation
{
public:
    explicit TokenFadeClock(TokenFade *fade) : m_fade(fade) {}
    int duration() const override { return m_duration; }
    void setDuration(int duration) { m_duration = duration; }

protected:
    void updateCurrentTime(int currentTime) override;

private:
    TokenFade *m_fade;
    int m_duration = 360;
};

// `tokens` maps a name to a color (a Qt color string or a color); each name
// that is a writable color property of `target` is written there. The
// first map snaps; every later one fades from the colors on screen
// (mid-fade included) to the new ones, each channel (alpha too) mixed
// linearly by an OutCubic progress over `duration` ms (0 snaps). A name
// the target lacks is ignored; a token the map leaves out keeps its color.
// A property is written only when its color moves, so the bindings on a
// token a switch leaves alone never run, and the clock stops when the fade
// ends: nothing runs at rest.
class TokenFade : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QObject *target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(QVariantMap tokens READ tokens WRITE setTokens NOTIFY tokensChanged)
    Q_PROPERTY(int duration READ duration WRITE setDuration NOTIFY durationChanged)

public:
    explicit TokenFade(QObject *parent = nullptr);
    ~TokenFade() override;

    QObject *target() const { return m_target; }
    void setTarget(QObject *target);
    QVariantMap tokens() const { return m_tokens; }
    void setTokens(const QVariantMap &tokens);
    int duration() const { return m_job.duration(); }
    void setDuration(int duration);

signals:
    void targetChanged();
    void tokensChanged();
    void durationChanged();

private:
    friend class TokenFadeClock;
    using Rgba = std::array<float, 4>;
    struct Slot
    {
        QString name;
        QMetaProperty property;
        Rgba from{};
        Rgba to{};
        Rgba shown{};
        bool known = false;
    };

    void bind();
    void retarget();
    void advance(float progress);
    void show(Slot &slot, const Rgba &rgba);

    TokenFadeClock m_job{this};
    QPointer<QObject> m_target;
    QVariantMap m_tokens;
    QList<Slot> m_slots;
    bool m_started = false;
};
