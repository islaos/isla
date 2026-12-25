// Timeline's lookups (line at a time, line end and progress, word fill), its line builder and the LRC parser.
#include "timeline.h"

#include "jstext.h"

#include <algorithm>
#include <cmath>

namespace {

// Math.min and Math.max: NaN wins.
double jsMin(double a, double b)
{
    return std::isnan(a) || std::isnan(b) ? std::nan("") : std::min(a, b);
}

double jsMax(double a, double b)
{
    return std::isnan(a) || std::isnan(b) ? std::nan("") : std::max(a, b);
}

double unit(double done, double span)
{
    return jsMax(0, jsMin(1, done / jsMax(1, span)));
}

qsizetype digitsAt(QStringView s, qsizetype i)
{
    qsizetype j = i;
    while (j < s.size() && s[j].unicode() >= '0' && s[j].unicode() <= '9')
        ++j;
    return j - i;
}

// One "[mm:ss]", "[mm:ss.xx]" or "[mm:ss:xx]" stamp at `i`: its time in
// ms and its end, or false.
bool stampAt(QStringView s, qsizetype i, double &ms, qsizetype &end)
{
    if (i >= s.size() || s[i] != u'[')
        return false;
    const qsizetype minutes = digitsAt(s, i + 1);
    qsizetype j = i + 1 + minutes;
    if (minutes == 0 || j >= s.size() || s[j] != u':')
        return false;
    const qsizetype secStart = j + 1;
    j = secStart + digitsAt(s, secStart);
    if (j == secStart)
        return false;
    if (j < s.size() && (s[j] == u'.' || s[j] == u':') && digitsAt(s, j + 1) > 0)
        j = j + 1 + digitsAt(s, j + 1);
    if (j >= s.size() || s[j] != u']')
        return false;
    QString sec = s.mid(secStart, j - secStart).toString();
    const qsizetype colon = sec.indexOf(u':');
    if (colon >= 0)
        sec[colon] = u'.';
    const double min = s.mid(i + 1, minutes).toString().toDouble();
    ms = jstext::round((min * 60 + sec.toDouble()) * 1000);
    end = j + 1;
    return true;
}

} // namespace

int Timeline::lineAt(double ms) const
{
    int lo = 0;
    int hi = size() - 1;
    int found = -1;
    while (lo <= hi) {
        const int mid = (lo + hi) >> 1;
        if (lineT[mid] <= ms) {
            found = mid;
            lo = mid + 1;
        } else {
            hi = mid - 1;
        }
    }
    return found;
}

double Timeline::lineEnd(int i) const
{
    if (i < 0 || i >= size())
        return 0;
    return i + 1 < size() ? lineT[i + 1] : lineT[i] + 5000;
}

double Timeline::lineProgress(int i, double ms) const
{
    if (i < 0 || i >= size())
        return 0;
    return unit(ms - lineT[i], lineEnd(i) - lineT[i]);
}

double Timeline::fill(int i, int k, double ms) const
{
    if (i < 0 || i >= size() || k < 0 || k >= wordCount(i))
        return 0;
    const int w = wordFrom[i] + k;
    const double t = wordT[w];
    double end = wordE[w];
    if (!(end > t))
        end = k + 1 < wordCount(i) ? wordT[w + 1] : jsMin(lineEnd(i), t + 900);
    return unit(ms - t, end - t);
}

// tidyLine: the line text trimmed; words with text kept, each trimmed, a
// gap where its raw text ends or the next one starts with a space.
void Timeline::addLine(double t, const QString &text, const QList<double> &ts, const QList<double> &es,
                       const QStringList &texts)
{
    lineT.append(t);
    lineText.append(jstext::trim(text));
    QList<int> kept;
    for (int k = 0; k < texts.size(); ++k)
        if (!texts[k].isEmpty())
            kept.append(k);
    for (int n = 0; n < kept.size(); ++n) {
        const QString &raw = texts[kept[n]];
        const bool next = n + 1 < kept.size() && jstext::isRegexSpace(texts[kept[n + 1]].front());
        wordT.append(ts[kept[n]]);
        wordE.append(es[kept[n]]);
        wordText.append(jstext::trim(raw));
        wordGap.append(jstext::isRegexSpace(raw.back()) || next);
    }
    wordFrom.append(int(wordT.size()));
}

Timeline Timeline::fromLrc(QStringView lrc)
{
    struct Row
    {
        double t;
        QString text;
    };
    QList<Row> rows;
    const QList<QStringView> raws = lrc.split(u'\n');
    for (qsizetype r = 0; r < raws.size(); ++r) {
        QStringView raw = raws[r];
        if (r + 1 < raws.size() && raw.endsWith(u'\r'))
            raw.chop(1);
        QList<double> times;
        qsizetype at = 0;
        double ms = 0;
        while (stampAt(raw, at, ms, at))
            times.append(ms);
        const QString text = jstext::trim(raw.mid(at));
        for (double t : times)
            rows.append({t, text});
    }
    // Stable: lines stamped alike (a translation under its line) keep the
    // file's order.
    std::stable_sort(rows.begin(), rows.end(), [](const Row &a, const Row &b) { return a.t < b.t; });
    Timeline out;
    for (const Row &row : rows)
        out.addLine(row.t, row.text, {}, {}, {});
    return out;
}
