// The QML type that installs one catalog's QTranslator and retranslates its engine.
#pragma once

#include <QObject>
#include <QQmlParserStatus>
#include <QStringList>
#include <QTranslator>
#include <qqmlintegration.h>

class Translator : public QObject, public QQmlParserStatus
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT
    // "system" follows the message locale; otherwise a code from `available`.
    Q_PROPERTY(QString language MEMBER m_language NOTIFY languageChanged)
    Q_PROPERTY(QString catalogDir MEMBER m_catalogDir NOTIFY catalogDirChanged)
    // The catalog in use, empty while the source text shows.
    Q_PROPERTY(QString active READ active NOTIFY activeChanged)
    Q_PROPERTY(QStringList available READ available NOTIFY catalogDirChanged)

public:
    explicit Translator(QObject *parent = nullptr);
    ~Translator() override;

    QString active() const { return m_active; }
    QStringList available() const;
    // A catalog's own name for its language: "Português (Brasil)".
    Q_INVOKABLE static QString nameOf(const QString &code);

    void classBegin() override {}
    void componentComplete() override;

signals:
    void languageChanged();
    void catalogDirChanged();
    void activeChanged();

private:
    void apply();
    void retranslateLater();

    QString m_language = QStringLiteral("system");
    QString m_catalogDir = QStringLiteral(":/isla/i18n");
    QString m_active;
    QTranslator m_translator;
    bool m_complete = false;
};
