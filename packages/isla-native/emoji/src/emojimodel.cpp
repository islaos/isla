// EmojiModel: the emoji search's result rows, each new result applied as removed, inserted and changed rows, never a reset.
#include "emojimodel.h"

#include <algorithm>

void EmojiModel::setRows(std::shared_ptr<const EmojiIndex> source, std::vector<int> rows)
{
    const int before = count();
    const int after = int(rows.size());
    const int common = std::min(before, after);
    // The rows both results hold whose entry differs: [first, last].
    int first = 0;
    while (first < common && m_rows[size_t(first)] == rows[size_t(first)])
        ++first;
    int last = common - 1;
    while (last >= first && m_rows[size_t(last)] == rows[size_t(last)])
        --last;
    if (after < before) {
        beginRemoveRows({}, after, before - 1);
        m_rows.resize(size_t(after));
        endRemoveRows();
    }
    if (after > before)
        beginInsertRows({}, before, after - 1);
    m_index = std::move(source);
    m_rows = std::move(rows);
    if (after > before)
        endInsertRows();
    if (first <= last)
        emit dataChanged(index(first), index(last), {EmojiRole, NameRole});
    emit rowsChanged();
}

int EmojiModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : count();
}

const EmojiEntry *EmojiModel::entry(int row) const
{
    if (!m_index || row < 0 || row >= count())
        return nullptr;
    return &m_index->entries[size_t(m_rows[size_t(row)])];
}

QVariant EmojiModel::data(const QModelIndex &index, int role) const
{
    const EmojiEntry *e = entry(index.row());
    if (!e || index.parent().isValid())
        return {};
    if (role == EmojiRole)
        return e->emoji;
    if (role == NameRole)
        return e->name;
    return {};
}

QHash<int, QByteArray> EmojiModel::roleNames() const
{
    return {{EmojiRole, "emoji"}, {NameRole, "name"}};
}

QString EmojiModel::emojiAt(int row) const
{
    const EmojiEntry *e = entry(row);
    return e ? e->emoji : QString();
}

QString EmojiModel::nameAt(int row) const
{
    const EmojiEntry *e = entry(row);
    return e ? e->name : QString();
}
