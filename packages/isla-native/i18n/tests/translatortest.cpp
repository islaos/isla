// Isla.I18n: the fallback order, and QML text following a language change both ways.
#include "locales.h"

#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QTest>

class TranslatorTest : public QObject
{
    Q_OBJECT

private slots:
    void messageLocale()
    {
        QCOMPARE(isla::messageLocale("a", "b", "c"), "a");
        QCOMPARE(isla::messageLocale("", "b", "c"), "b");
        QCOMPARE(isla::messageLocale("", "", "c"), "c");
    }

    void pickCatalog_data()
    {
        QTest::addColumn<QString>("choice");
        QTest::addColumn<QString>("system");
        QTest::addColumn<QString>("picked");
        QTest::newRow("exact") << "system" << "pt_BR.UTF-8" << "pt_BR";
        QTest::newRow("modifier") << "system" << "pt_BR@euro" << "pt_BR";
        QTest::newRow("language") << "system" << "de_AT.UTF-8" << "de";
        QTest::newRow("unknown") << "system" << "fr_FR.UTF-8" << "en";
        QTest::newRow("posix") << "system" << "C" << "en";
        QTest::newRow("unset") << "system" << "" << "en";
        QTest::newRow("choice wins") << "en" << "pt_BR.UTF-8" << "en";
        QTest::newRow("chosen") << "pt_BR" << "en_US.UTF-8" << "pt_BR";
    }

    void pickCatalog()
    {
        QFETCH(QString, choice);
        QFETCH(QString, system);
        QFETCH(QString, picked);
        QCOMPARE(isla::pickCatalog(choice, system, {"de", "en", "pt_BR"}), picked);
        QCOMPARE(isla::pickCatalog("fr", system, {}), "");
    }

    void catalogName()
    {
        QCOMPARE(isla::catalogName("en"), "English");
        QCOMPARE(isla::catalogName("pt_BR"), QStringLiteral("Portugu\u00eas (Brasil)"));
        QCOMPARE(isla::catalogName("de"), "Deutsch");
        QCOMPARE(isla::catalogName("not-a-code"), "not-a-code");
    }

    void retranslates()
    {
        QQmlEngine engine;
        engine.addImportPath(ISLA_I18N_BUILD_QML);
        engine.rootContext()->setContextProperty("catalogs", ISLA_I18N_CATALOGS);
        QQmlComponent component(&engine, QUrl::fromLocalFile(ISLA_I18N_DATA "/Probe.qml"));
        std::unique_ptr<QObject> probe(component.create());
        QVERIFY2(probe, qPrintable(component.errorString()));
        QObject *translator = probe->property("translator").value<QObject *>();
        QTRY_COMPARE(probe->property("plain"), "Hello");
        QCOMPARE(probe->property("plural"), "2 files");

        translator->setProperty("language", "xx");
        QTRY_COMPARE(probe->property("plain"), "Ola");
        QCOMPARE(probe->property("scripted"), "Tchau");
        QCOMPARE(probe->property("plural"), "2 arquivos");
        probe->setProperty("count", 1);
        QCOMPARE(probe->property("plural"), "1 arquivo");

        translator->setProperty("language", "en");
        QTRY_COMPARE(probe->property("plain"), "Hello");
        QCOMPARE(probe->property("scripted"), "Bye");
    }
};

QTEST_GUILESS_MAIN(TranslatorTest)
#include "translatortest.moc"
