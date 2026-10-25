// EmojiSearch: parses emoji-test.txt on a pool thread at the first search, then ranks every query synchronously into its model.
#include "emojisearch.h"

#include "emojirank.h"

EmojiSearch::EmojiSearch(QObject *parent) : QObject(parent), m_model(new EmojiModel(this))
{
    m_pool.setMaxThreadCount(1);
}

EmojiSearch::~EmojiSearch()
{
    // The parse job posts to `this`: it must end before the QObject does,
    // whose destructor then drops the posted result.
    m_pool.waitForDone();
}

void EmojiSearch::setPath(const QString &path)
{
    if (m_path == path)
        return;
    m_path = path;
    emit pathChanged();
}

void EmojiSearch::setLimit(int limit)
{
    if (m_limit == limit)
        return;
    m_limit = limit;
    emit limitChanged();
}

void EmojiSearch::search(const QString &query)
{
    m_query = query;
    if (!m_started)
        startParse();
    if (m_index)
        m_model->setRows(m_index, EmojiRank::search(*m_index, m_query, m_limit));
}

void EmojiSearch::startParse()
{
    m_started = true;
    m_pool.start([this, path = m_path] {
        std::shared_ptr<const EmojiIndex> index = loadEmojiTest(path);
        QMetaObject::invokeMethod(
            this, [this, index = std::move(index)]() mutable { parsed(std::move(index)); }, Qt::QueuedConnection);
    });
}

void EmojiSearch::parsed(std::shared_ptr<const EmojiIndex> index)
{
    if (!index) {
        m_missing = true;
        emit missingChanged();
        return;
    }
    m_index = std::move(index);
    emit readyChanged();
    search(m_query);
}
