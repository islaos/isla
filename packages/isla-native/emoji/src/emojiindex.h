// EmojiIndex: Unicode's emoji-test.txt parsed once into immutable entries, each with its name's words already folded for search.
#pragma once

#include <QtCore/qstring.h>
#include <QtCore/qstringlist.h>

#include <memory>
#include <vector>

// One fully qualified emoji, skin tone variants left out (each base emoji
// once), in the file's order.
struct EmojiEntry
{
    QString emoji;
    QString name;
    // The name lowercased and split on whitespace and ":,.-", empty pieces
    // kept: what the search compares a query word with.
    QStringList words;
    // The subgroup's words ("face smiling"), split on single spaces.
    QStringList kinds;
};

// Never written after parse: threads share it as a const pointer.
struct EmojiIndex
{
    std::vector<EmojiEntry> entries;
};

// emoji-test.txt's text: the "# subgroup: " lines name the following
// entries' subgroup ("-" read as a space), and only "; fully-qualified"
// lines whose name lacks "skin tone" count.
std::shared_ptr<const EmojiIndex> parseEmojiTest(const QString &text);

// The file at `path`, read as UTF-8 and parsed; null when it cannot be read.
std::shared_ptr<const EmojiIndex> loadEmojiTest(const QString &path);
