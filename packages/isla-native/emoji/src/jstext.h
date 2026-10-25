// JsText: the few JavaScript string rules the emoji search was written in (its whitespace, trim, regex split), kept exact so the ranking matches it.
#pragma once

#include <QtCore/qstring.h>
#include <QtCore/qstringlist.h>

namespace JsText {

// ECMAScript's WhiteSpace and LineTerminator, what a regex's \s and
// String.prototype.trim match: QChar::isSpace differs on U+FEFF and U+0085.
bool isSpace(char16_t c);

// String.prototype.trim.
QString trimmed(QStringView s);

// s.split(/[...]+/) for the class `isSeparator`: pieces between maximal
// runs of separators, empty pieces kept (a leading or trailing run gives
// one), as JavaScript's split keeps them.
template <typename Separator>
QStringList splitRuns(QStringView s, Separator isSeparator)
{
    QStringList out;
    qsizetype start = 0;
    qsizetype i = 0;
    const qsizetype n = s.size();
    while (i < n) {
        if (!isSeparator(s[i].unicode())) {
            ++i;
            continue;
        }
        out.append(s.sliced(start, i - start).toString());
        while (i < n && isSeparator(s[i].unicode()))
            ++i;
        start = i;
    }
    out.append(s.sliced(start).toString());
    return out;
}

} // namespace JsText
