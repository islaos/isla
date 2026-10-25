// EmojiIndex: emoji-test.txt's fully qualified entries and their subgroups, with each name's search words folded once.
#include "emojiindex.h"

#include "jstext.h"

#include <QtCore/qfile.h>
#include <QtCore/qregularexpression.h>

namespace {

// JavaScript's /#\s(\S+)\sE\d+\.\d+\s(.+)$/ with its own classes spelled
// out: PCRE's \s, `.` and `$` differ from JavaScript's (ASCII only, any
// character but "\n", before a final "\n").
const QString kSpace = QStringLiteral(
    "\\t\\n\\x{0B}\\f\\r \\x{A0}\\x{1680}\\x{2000}-\\x{200A}\\x{2028}\\x{2029}\\x{202F}\\x{205F}\\x{3000}\\x{FEFF}");

const QRegularExpression &entryPattern()
{
    static const QRegularExpression pattern(QStringLiteral("#[%1]([^%1]+)[%1]E\\d+\\.\\d+[%1]([^\\n\\r\\x{2028}\\x{2029}]+)\\z")
                                                .arg(kSpace));
    return pattern;
}

bool isNameSeparator(char16_t c)
{
    return c == u':' || c == u',' || c == u'.' || c == u'-' || JsText::isSpace(c);
}

} // namespace

std::shared_ptr<const EmojiIndex> parseEmojiTest(const QString &text)
{
    auto index = std::make_shared<EmojiIndex>();
    const QLatin1StringView subgroup("# subgroup: ");
    QString sub;
    QStringList kinds{QString()};
    for (QStringView line : QStringTokenizer(text, u'\n')) {
        if (line.startsWith(subgroup)) {
            sub = JsText::trimmed(line.sliced(subgroup.size()));
            sub.replace(u'-', u' ');
            kinds = sub.split(u' ');
            continue;
        }
        if (line.startsWith(u'#') || !line.contains(QLatin1StringView("; fully-qualified")))
            continue;
        // "1F600 ; fully-qualified # 😀 E1.0 grinning face"
        const QRegularExpressionMatch m = entryPattern().matchView(line);
        if (!m.hasMatch() || m.capturedView(2).contains(QLatin1StringView("skin tone")))
            continue;
        const QString name = m.captured(2);
        index->entries.push_back({m.captured(1), name, JsText::splitRuns(name.toLower(), isNameSeparator), kinds});
    }
    return index;
}

std::shared_ptr<const EmojiIndex> loadEmojiTest(const QString &path)
{
    QFile file(path);
    if (path.isEmpty() || !file.open(QIODevice::ReadOnly))
        return nullptr;
    return parseEmojiTest(QString::fromUtf8(file.readAll()));
}
