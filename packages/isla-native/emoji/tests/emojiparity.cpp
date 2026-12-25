// The emoji search's parity test: Isla.Emoji's parse and every result list against the original JavaScript, run in Qt's own JS engine, over thousands of queries made from the data.
#include "emojirank.h"

#include <QtCore/qfile.h>
#include <QtQml/qjsengine.h>
#include <QtTest/qtest.h>

#include <set>

using namespace Qt::StringLiterals;

namespace {

// Larger than the file: the whole result list is compared, not a top.
constexpr int kAll = 1000000;

QString readText(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        qFatal("cannot read %s", qPrintable(path));
    return QString::fromUtf8(file.readAll());
}

QString joinEmoji(const EmojiIndex &index, const std::vector<int> &rows)
{
    QStringList out;
    for (int row : rows)
        out.append(index.entries[size_t(row)].emoji);
    return out.join(u'\n');
}

} // namespace

class EmojiParity : public QObject
{
    Q_OBJECT

private:
    std::shared_ptr<const EmojiIndex> m_index;
    QJSEngine m_engine;
    QJSValue m_run;

    // The reference's emoji for `query`, then ours, all of them; ours cut
    // at 400 must be the reference's first 400.
    void check(const QString &query)
    {
        const QString expected = m_run.call({query, kAll}).toString();
        const QString actual = joinEmoji(*m_index, EmojiRank::search(*m_index, query, kAll));
        QVERIFY2(actual == expected, qPrintable(u"query \"%1\"\nexpected %2\nactual   %3"_s.arg(
                                         query, expected.left(400), actual.left(400))));
        const QString top = joinEmoji(*m_index, EmojiRank::search(*m_index, query, 400));
        QVERIFY2(top == expected.split(u'\n').mid(0, 400).join(u'\n'),
                 qPrintable(u"query \"%1\" cut at 400"_s.arg(query)));
    }

    // Every prefix of every word of every name; every 8th name whole,
    // upper case and reversed with odd spacing; 1000 prefix pairs. About
    // 8000 queries, a minute of the reference's JavaScript.
    QStringList generated() const
    {
        std::set<QString> prefixes;
        std::set<QString> queries;
        size_t row = 0;
        for (const EmojiEntry &e : m_index->entries) {
            const QStringList words = e.name.split(u' ', Qt::SkipEmptyParts);
            for (const QString &w : words)
                for (qsizetype n = 1; n <= w.size(); ++n)
                    prefixes.insert(w.first(n));
            if (row++ % 8 != 0)
                continue;
            QStringList reversed = words;
            std::reverse(reversed.begin(), reversed.end());
            queries.insert(e.name);
            queries.insert(e.name.toUpper());
            queries.insert(u"  "_s + reversed.join(u" \t") + u'\u00a0');
        }
        qInfo("%zu word prefixes", prefixes.size());
        const std::vector<QString> list(prefixes.cbegin(), prefixes.cend());
        const size_t n = list.size();
        for (size_t k = 0; k < 1000; ++k)
            queries.insert(list[(k * 7919) % n] + u' ' + list[(k * 104729 + 13) % n]);
        queries.insert(prefixes.cbegin(), prefixes.cend());
        return QStringList(queries.cbegin(), queries.cend());
    }

private slots:
    void initTestCase()
    {
        const QString data = readText(qEnvironmentVariable("ISLA_EMOJI_TEST"));
        m_index = parseEmojiTest(data);
        const QJSValue result
            = m_engine.evaluate(readText(QStringLiteral(EMOJI_REFERENCE)), QStringLiteral(EMOJI_REFERENCE));
        QVERIFY2(!result.isError(), qPrintable(result.toString()));
        const QJSValue parsed = m_engine.globalObject().property(u"load"_s).call({data});
        QVERIFY2(!parsed.isError(), qPrintable(parsed.toString()));
        QStringList ours;
        for (const EmojiEntry &e : m_index->entries)
            ours.append(e.emoji + u'\t' + e.name + u'\t' + e.kinds.join(u' '));
        QCOMPARE(ours.join(u'\n'), parsed.toString());
        QVERIFY(m_index->entries.size() > 1000);
        m_run = m_engine.globalObject().property(u"run"_s);
    }

    void samples()
    {
        for (const char *q :
             {"smile", "fire", "heart",     "cat face", "thumbs up", "rocket", "flag br", "sea",   "hands",   "party",
              "moon",  "red",  "face with", "star",     "",          "tree",   "car",     "clock", "smiling", "hearts"})
            check(QString::fromUtf8(q));
    }

    void blanksAndCase()
    {
        for (const QString &q : {u" "_s, u"\t"_s, u"\u00a0"_s, u"\ufeff"_s, u"\u2028"_s, u"\u0085"_s, u" fire  "_s,
                                 u"FiRe\u3000TRUCK"_s, u"\ufeffsmile"_s, u"\u0085smile"_s, u"ing"_s, u"es"_s, u"ses"_s,
                                 u"singing"_s, u"flag:"_s, u"o\u2019clock"_s})
            check(q);
    }

    void generatedQueries()
    {
        const QStringList queries = generated();
        qInfo("%lld generated queries", qlonglong(queries.size()));
        QVERIFY(queries.size() > 5000);
        for (const QString &q : queries) {
            check(q);
            if (QTest::currentTestFailed())
                return;
        }
    }
};

QTEST_GUILESS_MAIN(EmojiParity)
#include "emojiparity.moc"
