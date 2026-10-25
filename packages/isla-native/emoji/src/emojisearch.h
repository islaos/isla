// EmojiSearch: the launcher's emoji search, the file parsed once off the GUI thread and each query ranked on it into `model`.
#pragma once

#include "emojiindex.h"
#include "emojimodel.h"

#include <QtCore/qobject.h>
#include <QtCore/qthreadpool.h>
#include <QtQml/qqml.h>

#include <memory>

// `path` is emoji-test.txt's; nothing is read before the first search(),
// which starts the parse on a thread of its own and answers once it lands.
// Each search then runs here, on the GUI thread: the worst query (one
// letter, every entry scored, the sort and the model update) measured
// about 0.1 ms, under 0.5 ms at 1 GHz, cheaper than a thread hop.
// `model` always holds the latest query's results, at most `limit` rows.
class EmojiSearch : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString path READ path WRITE setPath NOTIFY pathChanged)
    Q_PROPERTY(int limit READ limit WRITE setLimit NOTIFY limitChanged)
    // The file is parsed and searches answer.
    Q_PROPERTY(bool ready READ ready NOTIFY readyChanged)
    // The file could not be read (or `path` is empty): no search answers.
    Q_PROPERTY(bool missing READ missing NOTIFY missingChanged)
    Q_PROPERTY(EmojiModel *model READ model CONSTANT)

public:
    explicit EmojiSearch(QObject *parent = nullptr);
    ~EmojiSearch() override;

    QString path() const { return m_path; }
    void setPath(const QString &path);
    int limit() const { return m_limit; }
    void setLimit(int limit);
    bool ready() const { return m_index != nullptr; }
    bool missing() const { return m_missing; }
    EmojiModel *model() const { return m_model; }

    Q_INVOKABLE void search(const QString &query);

signals:
    void pathChanged();
    void limitChanged();
    void readyChanged();
    void missingChanged();

private:
    void startParse();
    void parsed(std::shared_ptr<const EmojiIndex> index);

    QString m_path;
    QString m_query;
    int m_limit = 400;
    bool m_started = false;
    bool m_missing = false;
    std::shared_ptr<const EmojiIndex> m_index;
    EmojiModel *m_model;
    // One parse job; the destructor waits for it.
    QThreadPool m_pool;
};
