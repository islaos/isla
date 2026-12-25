// EmojiModel's updates: typing and erasing queries, a view's copy kept only from the model's row signals must always equal the model, under Qt's model tester.
#include "emojimodel.h"
#include "emojirank.h"

#include <QtTest/qabstractitemmodeltester.h>
#include <QtTest/qtest.h>

using namespace Qt::StringLiterals;

class EmojiModelTest : public QObject
{
    Q_OBJECT

private:
    EmojiModel m_model;
    // What a view holds: built only from the signals.
    QStringList m_view;

    QStringList modelRows() const
    {
        QStringList out;
        for (int i = 0; i < m_model.count(); ++i)
            out.append(m_model.data(m_model.index(i), EmojiModel::EmojiRole).toString());
        return out;
    }

private slots:
    void initTestCase()
    {
        connect(&m_model, &QAbstractItemModel::rowsInserted, this, [this](const QModelIndex &, int first, int last) {
            for (int i = first; i <= last; ++i)
                m_view.insert(i, m_model.emojiAt(i));
        });
        connect(&m_model, &QAbstractItemModel::rowsRemoved, this,
                [this](const QModelIndex &, int first, int last) { m_view.remove(first, last - first + 1); });
        connect(&m_model, &QAbstractItemModel::dataChanged, this,
                [this](const QModelIndex &from, const QModelIndex &to) {
                    for (int i = from.row(); i <= to.row(); ++i)
                        m_view[i] = m_model.emojiAt(i);
                });
        connect(&m_model, &QAbstractItemModel::modelReset, this, [] { QFAIL("a reset"); });
    }

    void typing()
    {
        QFile file(qEnvironmentVariable("ISLA_EMOJI_TEST"));
        QVERIFY(file.open(QIODevice::ReadOnly));
        const auto data = parseEmojiTest(QString::fromUtf8(file.readAll()));
        QAbstractItemModelTester tester(&m_model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        // Typed letter by letter, erased, then queries that grow, shrink to
        // nothing and come back.
        QStringList queries;
        for (const QString &word : {u"smiling face"_s, u"fire"_s, u"cat"_s}) {
            for (qsizetype n = 0; n <= word.size(); ++n)
                queries.append(word.first(n));
            for (qsizetype n = word.size(); n >= 0; --n)
                queries.append(word.first(n));
        }
        queries << u"zzz"_s << u"a"_s << u"x"_s << u""_s << u"heart"_s << u"hearts"_s << u"zzz"_s << u""_s;
        for (const QString &q : queries) {
            const std::vector<int> rows = EmojiRank::search(*data, q, 400);
            m_model.setRows(data, rows);
            QStringList expected;
            for (int row : rows)
                expected.append(data->entries[size_t(row)].emoji);
            QCOMPARE(modelRows(), expected);
            QVERIFY2(m_view == expected, qPrintable(u"the view's copy differs after \"%1\""_s.arg(q)));
        }
    }
};

QTEST_GUILESS_MAIN(EmojiModelTest)
#include "emojimodeltest.moc"
