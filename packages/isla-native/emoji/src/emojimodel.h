// EmojiModel: the latest emoji search's results as a list model (roles emoji and name), rows read straight from the shared index.
#pragma once

#include "emojiindex.h"

#include <QtCore/qabstractitemmodel.h>
#include <QtQml/qqml.h>

#include <memory>
#include <vector>

class EmojiModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("EmojiSearch owns its model")

    // Emitted on every new result, even one of the same size, so a binding
    // on emojiAt or nameAt reads again.
    Q_PROPERTY(int count READ count NOTIFY rowsChanged)

public:
    enum Role { EmojiRole = Qt::UserRole + 1, NameRole };

    explicit EmojiModel(QObject *parent = nullptr) : QAbstractListModel(parent) {}

    int count() const { return int(m_rows.size()); }
    // Replaces every row with `rows`, entries of `source`: the rows beyond
    // the new count removed, the new ones inserted, and the changed ones in
    // between reported as changed, so the view keeps its delegates. A reset
    // would make GridView cancel delegates it is still creating at their
    // old rows ("DelegateModel::cancel: index out range").
    void setRows(std::shared_ptr<const EmojiIndex> source, std::vector<int> rows);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    // Row `row`'s emoji and name, "" out of range.
    Q_INVOKABLE QString emojiAt(int row) const;
    Q_INVOKABLE QString nameAt(int row) const;

signals:
    void rowsChanged();

private:
    const EmojiEntry *entry(int row) const;

    std::shared_ptr<const EmojiIndex> m_index;
    std::vector<int> m_rows;
};
