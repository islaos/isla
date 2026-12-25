// Timeline: one track's timed lyrics in contiguous arrays, parsed once from LRC or a Lyricsfile, and the lookups the clock runs per frame.
#pragma once

#include <QtCore/qlist.h>
#include <QtCore/qstring.h>
#include <QtCore/qstringlist.h>

// Line i starts at lineT[i] (ms) and reads lineText[i] ("" is an
// instrumental break); its words are wordFrom[i] .. wordFrom[i + 1] - 1 of
// the word arrays, none when the line has no word timing. A word starts at
// wordT, ends at wordE (-1 when the file gave no end) and reads wordText;
// wordGap says a space follows it. Times are doubles, as the JavaScript
// they replace kept them (NaN where a number did not parse).
struct Timeline
{
    QList<double> lineT;
    QStringList lineText;
    QList<int> wordFrom{0};
    QList<double> wordT;
    QList<double> wordE;
    QStringList wordText;
    QList<bool> wordGap;

    // "[mm:ss.xx] text" lines; several stamps repeat a line; sorted by time,
    // equal stamps in the file's order.
    static Timeline fromLrc(QStringView lrc);
    // The `lines` sequence of a Lyricsfile (YAML), the subset LRCLIB writes.
    static Timeline fromLyricsfile(QStringView yaml);

    int size() const { return int(lineT.size()); }
    int wordCount(int line) const { return wordFrom[line + 1] - wordFrom[line]; }
    bool hasWords() const { return !wordT.isEmpty(); }

    // The last line with t <= ms by binary search, -1 before the first.
    int lineAt(double ms) const;
    // When line i ends: the next line's start, or 5 s after its own.
    double lineEnd(int i) const;
    // 0..1 through line i at `ms`.
    double lineProgress(int i, double ms) const;
    // 0..1 of word k of line i sung at `ms` (NaN where a time is NaN).
    double fill(int i, int k, double ms) const;

    // Appends line text with its words (raw, as the file spells them).
    void addLine(double t, const QString &text, const QList<double> &ts, const QList<double> &es,
                 const QStringList &texts);
};
