// Which catalog a language choice loads: the pure part of Isla.I18n.
#pragma once

#include <QString>
#include <QStringList>

namespace isla {

// The POSIX message locale: LC_ALL, else LC_MESSAGES, else LANG.
QString messageLocale(const QString &lcAll, const QString &lcMessages, const QString &lang);

// The catalog for `choice` ("system" or a code like "pt_BR") among `available`:
// the exact locale, then its language, then English. Empty if none is there,
// which leaves the English source text.
QString pickCatalog(const QString &choice, const QString &systemLocale, const QStringList &available);

// A catalog's own name for its language: "English", "Português (Brasil)".
QString catalogName(const QString &code);

} // namespace isla
