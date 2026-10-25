// JsText: JavaScript's whitespace and trim, as the emoji search's original code saw them.
#include "jstext.h"

namespace JsText {

bool isSpace(char16_t c)
{
    switch (c) {
    case 0x09: // tab
    case 0x0A: // line feed
    case 0x0B: // vertical tab
    case 0x0C: // form feed
    case 0x0D: // carriage return
    case 0x20:
    case 0xA0:
    case 0x1680:
    case 0x2028: // line separator
    case 0x2029: // paragraph separator
    case 0x202F:
    case 0x205F:
    case 0x3000:
    case 0xFEFF:
        return true;
    default:
        return c >= 0x2000 && c <= 0x200A;
    }
}

QString trimmed(QStringView s)
{
    qsizetype from = 0;
    qsizetype to = s.size();
    while (from < to && isSpace(s[from].unicode()))
        ++from;
    while (to > from && isSpace(s[to - 1].unicode()))
        --to;
    return s.sliced(from, to - from).toString();
}

} // namespace JsText
