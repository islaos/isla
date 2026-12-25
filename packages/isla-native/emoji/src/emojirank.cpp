// EmojiRank: emoji name search, scored word by word and sorted, the same results the launcher's JavaScript search gave.
#include "emojirank.h"

#include "jstext.h"

#include <algorithm>
#include <numeric>

namespace EmojiRank {

QStringList queryWords(const QString &query)
{
    QStringList words = JsText::splitRuns(query.toLower(), JsText::isSpace);
    words.removeAll(QString());
    return words;
}

QString stem(const QString &q)
{
    // The leftmost suffix that ends the word: "ing" starts before "es",
    // which starts before "e" or "s".
    qsizetype cut = 0;
    if (q.endsWith(QLatin1StringView("ing")))
        cut = 3;
    else if (q.endsWith(QLatin1StringView("es")))
        cut = 2;
    else if (q.endsWith(u'e') || q.endsWith(u's'))
        cut = 1;
    return q.size() - cut >= 3 ? q.first(q.size() - cut) : q;
}

namespace {

int hit(const QString &w, const QString &q, const QString &s)
{
    if (w == q)
        return 8;
    if (w.startsWith(q))
        return 6;
    return s != q && w.startsWith(s) ? 4 : 0;
}

} // namespace

int wordScore(const EmojiEntry &entry, const QString &q, const QString &s)
{
    if (hit(entry.words.first(), q, s) > 0)
        return 10;
    int best = 0;
    for (const QString &w : entry.words)
        best = std::max(best, hit(w, q, s));
    if (best > 0)
        return best;
    // Inside a word only for longer words: "sea" is no "nauseated".
    if (q.size() >= 4 && entry.name.contains(q))
        return 2;
    const bool kind
        = std::any_of(entry.kinds.cbegin(), entry.kinds.cend(), [&q](const QString &k) { return k.startsWith(q); });
    return kind ? 1 : 0;
}

namespace {

struct Hit
{
    int score;
    qsizetype length;
    int row;
};

// The score of `entry` for every query word, or 0 when one misses.
int entryScore(const EmojiEntry &entry, const QStringList &qs, const QStringList &stems)
{
    int total = 0;
    for (qsizetype j = 0; j < qs.size(); ++j) {
        const int s = wordScore(entry, qs[j], stems[j]);
        if (s == 0)
            return 0;
        total += s;
    }
    return total;
}

} // namespace

std::vector<int> search(const EmojiIndex &index, const QString &query, int limit)
{
    const int count = int(index.entries.size());
    const QStringList qs = queryWords(query);
    std::vector<int> rows;
    if (limit <= 0)
        return rows;
    if (qs.isEmpty()) {
        rows.resize(std::min(count, limit));
        std::iota(rows.begin(), rows.end(), 0);
        return rows;
    }
    QStringList stems;
    for (const QString &q : qs)
        stems.append(stem(q));
    std::vector<Hit> hits;
    hits.reserve(index.entries.size());
    for (int i = 0; i < count; ++i) {
        const EmojiEntry &entry = index.entries[i];
        if (const int score = entryScore(entry, qs, stems))
            hits.push_back({score, entry.name.size(), i});
    }
    // A total order (the row breaks every tie), so a partial sort keeps
    // exactly what JavaScript's stable sort put first.
    const auto keep = std::min(hits.size(), size_t(limit));
    std::partial_sort(hits.begin(), hits.begin() + keep, hits.end(), [](const Hit &a, const Hit &b) {
        if (a.score != b.score)
            return a.score > b.score;
        if (a.length != b.length)
            return a.length < b.length;
        return a.row < b.row;
    });
    rows.reserve(keep);
    for (size_t i = 0; i < keep; ++i)
        rows.push_back(hits[i].row);
    return rows;
}

} // namespace EmojiRank
