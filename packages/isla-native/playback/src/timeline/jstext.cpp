// V4's trim, regex classes, parseInt, Math.round and JSON string literal, for the lyrics parsers.
#include "jstext.h"

#include <cmath>

namespace jstext {

namespace {

bool isTrimSpace(QChar c)
{
    return c.isSpace() || c.unicode() == 0xfeff;
}

int digitValue(QChar c, int radix)
{
    const char16_t u = c.unicode();
    int d = 99;
    if (u >= '0' && u <= '9')
        d = u - '0';
    else if (u >= 'a' && u <= 'z')
        d = u - 'a' + 10;
    else if (u >= 'A' && u <= 'Z')
        d = u - 'A' + 10;
    return d < radix ? d : -1;
}

int hexValue(QChar c)
{
    return digitValue(c, 16);
}

// One escape after a backslash at `s[i]`; advances `i` past it.
bool readEscape(QStringView s, qsizetype &i, QString &out)
{
    if (i >= s.size())
        return false;
    const char16_t e = s[i].unicode();
    ++i;
    switch (e) {
    case '"':
        out += u'"';
        return true;
    case '\\':
        out += u'\\';
        return true;
    case '/':
        out += u'/';
        return true;
    case 'b':
        out += u'\b';
        return true;
    case 'f':
        out += u'\f';
        return true;
    case 'n':
        out += u'\n';
        return true;
    case 'r':
        out += u'\r';
        return true;
    case 't':
        out += u'\t';
        return true;
    case 'u':
        break;
    default:
        return false;
    }
    if (s.size() - i < 4)
        return false;
    char16_t code = 0;
    for (int k = 0; k < 4; ++k) {
        const int h = hexValue(s[i + k]);
        if (h < 0)
            return false;
        code = char16_t(code * 16 + h);
    }
    i += 4;
    out += QChar(code);
    return true;
}

} // namespace

QString trim(QStringView s)
{
    qsizetype start = 0;
    qsizetype end = s.size();
    while (start < end && isTrimSpace(s[start]))
        ++start;
    while (end > start && isTrimSpace(s[end - 1]))
        --end;
    return s.mid(start, end - start).toString();
}

bool isRegexSpace(QChar c)
{
    const char16_t u = c.unicode();
    if ((u >= 0x09 && u <= 0x0d) || u == 0x20 || u == 0xa0 || u == 0x1680)
        return true;
    if (u >= 0x2000 && u <= 0x200a)
        return true;
    return u == 0x2028 || u == 0x2029 || u == 0x202f || u == 0x205f || u == 0x3000 || u == 0xfeff;
}

bool isWordChar(QChar c)
{
    const char16_t u = c.unicode();
    return (u >= 'a' && u <= 'z') || (u >= 'A' && u <= 'Z') || (u >= '0' && u <= '9') || u == '_';
}

bool isLineTerminator(QChar c)
{
    const char16_t u = c.unicode();
    return u == '\n' || u == '\r' || u == 0x2028 || u == 0x2029;
}

double parseInt(QStringView s)
{
    const QString t = s.toString().trimmed();
    qsizetype i = 0;
    double sign = 1;
    if (i < t.size() && (t[i] == u'-' || t[i] == u'+')) {
        sign = t[i] == u'-' ? -1 : 1;
        ++i;
    }
    int radix = 10;
    if (t.size() - i >= 2 && t[i] == u'0' && (t[i + 1] == u'x' || t[i + 1] == u'X')) {
        i += 2;
        radix = 16;
    }
    double v = 0;
    bool any = false;
    for (; i < t.size(); ++i) {
        const int d = digitValue(t[i], radix);
        if (d < 0)
            break;
        v = v * radix + d;
        any = true;
    }
    return any ? sign * v : std::nan("");
}

double round(double x)
{
    const double r = std::floor(x);
    return x - r >= 0.5 ? r + 1 : r;
}

bool parseJsonString(QStringView s, QString &out)
{
    if (s.size() < 2 || s.front() != u'"')
        return false;
    out.clear();
    qsizetype i = 1;
    while (i < s.size()) {
        const QChar c = s[i++];
        if (c == u'"')
            return i == s.size();
        if (c.unicode() < 0x20)
            return false;
        if (c != u'\\')
            out += c;
        else if (!readEscape(s, i, out))
            return false;
    }
    return false;
}

} // namespace jstext
