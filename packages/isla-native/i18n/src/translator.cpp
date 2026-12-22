// Isla.I18n's Translator: loads the picked catalog and reruns the engine's bindings.
#include "translator.h"
#include "locales.h"

#include <QCoreApplication>
#include <QDir>
#include <QQmlEngine>

Translator::Translator(QObject *parent)
    : QObject(parent)
{
    connect(this, &Translator::languageChanged, this, &Translator::apply);
    connect(this, &Translator::catalogDirChanged, this, &Translator::apply);
}

Translator::~Translator()
{
    // A config reload drops this engine; the next one installs its own.
    if (!m_active.isEmpty())
        QCoreApplication::removeTranslator(&m_translator);
}

QStringList Translator::available() const
{
    QStringList codes;
    const auto files = QDir(m_catalogDir).entryList({QStringLiteral("isla_*.qm")}, QDir::Files, QDir::Name);
    for (const QString &file : files)
        codes << file.mid(5, file.size() - 8);
    return codes;
}

QString Translator::nameOf(const QString &code)
{
    return isla::catalogName(code);
}

void Translator::componentComplete()
{
    m_complete = true;
    apply();
}

void Translator::apply()
{
    if (!m_complete)
        return;
    const QString system = isla::messageLocale(qEnvironmentVariable("LC_ALL"), qEnvironmentVariable("LC_MESSAGES"),
                                               qEnvironmentVariable("LANG"));
    const QString code = isla::pickCatalog(m_language, system, available());
    if (code == m_active)
        return;
    if (!m_active.isEmpty())
        QCoreApplication::removeTranslator(&m_translator);
    m_active.clear();
    if (!code.isEmpty() && m_translator.load(u"isla_" + code, m_catalogDir)
        && QCoreApplication::installTranslator(&m_translator))
        m_active = code;
    retranslateLater();
    emit activeChanged();
}

void Translator::retranslateLater()
{
    // Queued: `language` is usually set from inside a binding.
    if (QQmlEngine *engine = qmlEngine(this))
        QMetaObject::invokeMethod(engine, &QQmlEngine::retranslate, Qt::QueuedConnection);
}
