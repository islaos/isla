// The string rules of QML's JavaScript (V4) the lyrics parsers relied on, so the C++ parsers read every file the same way.
#pragma once

#include <QtCore/qstring.h>

namespace jstext {

// String.prototype.trim: QChar::isSpace and U+FEFF.
QString trim(QStringView s);

// The regex class \s (YARR, no unicode flag).
bool isRegexSpace(QChar c);

// The regex class \w: [A-Za-z0-9_].
bool isWordChar(QChar c);

// What the regex `.` refuses: \n, \r, U+2028, U+2029.
bool isLineTerminator(QChar c);

// parseInt(s) with no radix: leading space skipped, a sign, 0x for hex; NaN without digits.
double parseInt(QStringView s);

// Math.round: the nearest integer, halves up.
double round(double x);

// JSON.parse of a string literal `s` (quotes included) into `out`; false where JSON.parse throws.
bool parseJsonString(QStringView s, QString &out);

} // namespace jstext
