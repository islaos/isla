// EmojiRank: the launcher's emoji search by name, which entries match a query and in what order, as pure functions over an EmojiIndex.
#pragma once

#include "emojiindex.h"

#include <QtCore/qstring.h>
#include <QtCore/qstringlist.h>

#include <vector>

namespace EmojiRank {

// The query lowercased and split on whitespace, empty words dropped.
QStringList queryWords(const QString &query);

// "smile" also finds "smiling", "hearts" finds "heart": one of "ing",
// "es", "e" or "s" cut from the end, kept only when 3 characters remain.
QString stem(const QString &q);

// One query word `q` (with its stem `s`) against one entry, 0 when it
// misses, in halves of a point: the name's first word hit 10; another word
// equal 8, started 6, started by the stem 4; inside the name (case
// sensitive, words of 4 characters or more) 2; a subgroup word started 1.
int wordScore(const EmojiEntry &entry, const QString &q, const QString &s);

// The rows of the entries every query word hits, at most `limit`: highest
// score first, then the shorter name ("fire" before "fire engine"), then
// the file's order. No query word gives the first `limit` entries.
std::vector<int> search(const EmojiIndex &index, const QString &query, int limit);

} // namespace EmojiRank
