// RowWindow: following the source's offset, binary searching the rows' tops and notifying each output only on change.
#include "rowwindow.h"

#include "follow.h"

#include <algorithm>

RowWindow::RowWindow(QObject *parent) : QObject(parent)
{
    m_idle.setSingleShot(true);
    m_idle.setInterval(700);
    connect(&m_idle, &QTimer::timeout, this, [this] { setMoving(false); });
}

void RowWindow::setTops(const QList<qreal> &tops)
{
    if (m_tops == tops)
        return;
    m_tops = tops;
    emit topsChanged();
    update();
}

void RowWindow::setKeys(const QStringList &keys)
{
    if (m_keys == keys)
        return;
    m_keys = keys;
    emit keysChanged();
    update();
}

void RowWindow::setSource(QObject *source)
{
    if (m_source == source)
        return;
    m_source = source;
    attach();
    emit sourceChanged();
}

void RowWindow::setSourceProperty(const QString &name)
{
    if (m_sourceProperty == name)
        return;
    m_sourceProperty = name;
    attach();
    emit sourcePropertyChanged();
}

void RowWindow::setViewport(qreal viewport)
{
    if (m_viewport == viewport)
        return;
    m_viewport = viewport;
    emit viewportChanged();
    update();
}

void RowWindow::setBuffer(qreal buffer)
{
    if (m_buffer == buffer)
        return;
    m_buffer = buffer;
    emit bufferChanged();
    update();
}

void RowWindow::setContent(QQuickItem *content)
{
    if (m_content == content)
        return;
    m_content = content;
    if (m_content)
        m_content->setY(-m_position);
    emit contentChanged();
}

int RowWindow::rowAt(qreal y) const
{
    const int count = rows();
    if (count == 0)
        return -1;
    const auto end = m_tops.cbegin() + count;
    const int row = int(std::upper_bound(m_tops.cbegin(), end, y) - m_tops.cbegin()) - 1;
    return std::clamp(row, 0, count - 1);
}

qreal RowWindow::topOf(int row) const
{
    if (rows() == 0)
        return 0;
    return m_tops.at(std::clamp(row, 0, rows() - 1));
}

// Reconnects to the source's notify signal and takes its current offset,
// which is not a move: `moving` stays as it is.
void RowWindow::attach()
{
    disconnect(m_moved);
    disconnect(m_destroyed);
    m_property = follow::property(m_source, m_sourceProperty);
    m_moved = follow::connect(m_source, m_property, this, "sourceMoved()");
    if (m_source)
        m_destroyed = connect(m_source, &QObject::destroyed, this, &RowWindow::sourceDestroyed);
    if (m_property.isValid())
        setPosition(follow::read(m_source, m_property));
}

void RowWindow::sourceMoved()
{
    if (!m_source || !m_property.isValid())
        return;
    const qreal position = follow::read(m_source, m_property);
    if (position == m_position)
        return;
    setMoving(true);
    m_idle.start();
    setPosition(position);
}

// The connections died with the source; the position stays put.
void RowWindow::sourceDestroyed()
{
    m_property = QMetaProperty();
    m_moved = {};
    m_destroyed = {};
    emit sourceChanged();
}

void RowWindow::setPosition(qreal position)
{
    if (m_position == position)
        return;
    m_position = position;
    if (m_content)
        m_content->setY(-m_position);
    emit positionChanged();
    update();
}

void RowWindow::setMoving(bool moving)
{
    if (m_moving == moving)
        return;
    m_moving = moving;
    emit movingChanged();
}

// first: the first row whose bottom is below position - buffer; last: the
// last row whose top is above position + viewport + buffer; both clamped
// to the rows, so the window never runs empty while there are rows.
void RowWindow::update()
{
    const int count = rows();
    int first = 0;
    int last = -1;
    QString key;
    if (count > 0) {
        const auto begin = m_tops.cbegin();
        const qreal above = m_position - m_buffer;
        const qreal below = m_position + m_viewport + m_buffer;
        first = int(std::upper_bound(begin + 1, m_tops.cend(), above) - (begin + 1));
        last = int(std::lower_bound(begin, begin + count, below) - begin) - 1;
        first = std::min(first, count - 1);
        last = std::clamp(last, first, count - 1);
        const int row = rowAt(m_position + 1);
        if (row < m_keys.size())
            key = m_keys.at(row);
    }
    const qreal total = m_tops.isEmpty() ? 0 : m_tops.last();
    const bool atStart = m_position <= 1;
    const bool atEnd = total <= m_viewport || m_position >= total - m_viewport - 1;

    if (m_first != first) {
        m_first = first;
        emit firstChanged();
    }
    if (m_last != last) {
        m_last = last;
        emit lastChanged();
    }
    if (m_key != key) {
        m_key = key;
        emit keyChanged();
    }
    if (m_atStart != atStart) {
        m_atStart = atStart;
        emit atStartChanged();
    }
    if (m_atEnd != atEnd) {
        m_atEnd = atEnd;
        emit atEndChanged();
    }
}
