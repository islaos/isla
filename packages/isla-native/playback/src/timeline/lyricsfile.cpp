// Timeline::fromLyricsfile: the `lines` sequence of a Lyricsfile (YAML) as LRCLIB writes it, row by row.
#include "timeline.h"

#include "jstext.h"

#include <cmath>
#include <optional>

namespace {

// A row of the `lines` block: "- key: value" (item) or "key: value".
struct Row
{
    qsizetype indent = 0;
    bool item = false;
    QString key;
    QStringView value;
};

struct Word
{
    double t = 0;
    double e = -1;
    QString text;
};

struct Line
{
    double t = 0;
    QString text;
    QList<Word> words;
};

// ^(\s*)(- )?(\w+):(.*)$, where `.` stops at a line terminator.
std::optional<Row> readRow(QStringView s)
{
    Row row;
    while (row.indent < s.size() && jstext::isRegexSpace(s[row.indent]))
        ++row.indent;
    qsizetype i = row.indent;
    if (s.mid(i, 2) == u"- ") {
        row.item = true;
        i += 2;
    }
    const qsizetype keyStart = i;
    while (i < s.size() && jstext::isWordChar(s[i]))
        ++i;
    if (i == keyStart || i >= s.size() || s[i] != u':')
        return std::nullopt;
    row.key = s.mid(keyStart, i - keyStart).toString();
    row.value = s.mid(i + 1);
    for (QChar c : row.value)
        if (jstext::isLineTerminator(c))
            return std::nullopt;
    return row;
}

// One YAML scalar as Lyricsfile writers emit it: 'single', "double" or plain.
QString scalar(QStringView raw)
{
    const QString v = jstext::trim(raw);
    const bool quoted = v.size() >= 2 && v.front() == v.back();
    if (quoted && v.front() == u'\'')
        return v.mid(1, v.size() - 2).replace(QStringLiteral("''"), QStringLiteral("'"));
    if (quoted && v.front() == u'"') {
        QString out;
        return jstext::parseJsonString(v, out) ? out : v.mid(1, v.size() - 2);
    }
    return v == u"~" || v == u"null" ? QString() : v;
}

void setEnd(Line &, double) {}

void setEnd(Word &word, double e)
{
    word.e = e;
}

template <typename Target>
void setKey(Target &target, const Row &row)
{
    if (row.key == u"text")
        target.text = scalar(row.value);
    else if (row.key == u"start_ms")
        target.t = jstext::parseInt(row.value);
    else if (row.key == u"end_ms")
        setEnd(target, jstext::parseInt(row.value));
}

struct State
{
    QList<Line> lines;
    bool inLines = false;
    qsizetype lineIndent = -1;
    Word *word = nullptr;

    Line *line() { return lines.isEmpty() ? nullptr : &lines.last(); }

    // An item: a new line at the first indent seen, else a new word.
    void item(const Row &row)
    {
        if (lineIndent < 0)
            lineIndent = row.indent;
        if (row.indent == lineIndent) {
            lines.append(Line());
            word = nullptr;
            setKey(lines.last(), row);
        } else if (line()) {
            line()->words.append(Word());
            word = &line()->words.last();
            setKey(*word, row);
        }
    }

    // A pair: on the current word when indented past the line's keys.
    void pair(const Row &row)
    {
        if (!line())
            return;
        if (word && row.indent > lineIndent + 2)
            setKey(*word, row);
        else
            setKey(*line(), row);
    }
};

bool isTop(QStringView row)
{
    return !row.isEmpty() && !jstext::isRegexSpace(row.front()) && row.front() != u'-';
}

bool isLinesKey(QStringView row)
{
    if (!row.startsWith(u"lines:"))
        return false;
    for (QChar c : row.mid(6))
        if (!jstext::isRegexSpace(c))
            return false;
    return true;
}

} // namespace

Timeline Timeline::fromLyricsfile(QStringView yaml)
{
    State s;
    for (QStringView piece : yaml.split(u'\n')) {
        QString row = piece.toString();
        const qsizetype cr = row.indexOf(u'\r');
        if (cr >= 0)
            row.remove(cr, 1);
        if (isTop(row)) {
            s.inLines = isLinesKey(row);
            continue;
        }
        if (!s.inLines)
            continue;
        if (const std::optional<Row> r = readRow(row))
            r->item ? s.item(*r) : s.pair(*r);
    }
    Timeline out;
    for (const Line &line : s.lines) {
        QList<double> ts, es;
        QStringList texts;
        for (const Word &w : line.words) {
            ts.append(w.t);
            es.append(w.e);
            texts.append(w.text);
        }
        out.addLine(line.t, line.text, ts, es, texts);
    }
    return out;
}
