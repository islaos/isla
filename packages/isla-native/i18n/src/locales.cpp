// Isla.I18n's locale fallback: "pt_BR.UTF-8" tries pt_BR, pt, then en.
#include "locales.h"

#include <QLocale>

namespace isla {

QString messageLocale(const QString &lcAll, const QString &lcMessages, const QString &lang)
{
    if (!lcAll.isEmpty())
        return lcAll;
    return lcMessages.isEmpty() ? lang : lcMessages;
}

QString pickCatalog(const QString &choice, const QString &systemLocale, const QStringList &available)
{
    // "pt_BR.UTF-8@euro" is pt_BR; "C" and "POSIX" match no catalog.
    const QString wanted = choice.isEmpty() || choice == u"system" ? systemLocale : choice;
    const QString name = wanted.section(u'.', 0, 0).section(u'@', 0, 0);
    for (const QString &code : {name, name.section(u'_', 0, 0), QStringLiteral("en")}) {
        if (available.contains(code))
            return code;
    }
    return {};
}

QString catalogName(const QString &code)
{
    const QLocale locale(code);
    const bool regional = code.contains(u'_');
    // Qt fills in a territory for a bare language ("American English").
    const bool english = !regional && locale.language() == QLocale::English;
    QString name = english ? QStringLiteral("English") : locale.nativeLanguageName();
    if (locale.language() == QLocale::C || name.isEmpty())
        return code;
    name[0] = name.at(0).toUpper();
    if (!regional)
        return name;
    return name.section(u' ', 0, 0) + u" (" + locale.nativeTerritoryName() + u')';
}

} // namespace isla
