// DocumentText: a TextEdit's document as its raw text, blocks joined by "\n", nothing else folded.
#include "documenttext.h"

#include <QtGui/qtextdocument.h>

void DocumentText::setDocument(QQuickTextDocument *document)
{
    if (m_document == document)
        return;
    m_document = document;
    emit documentChanged();
}

QString DocumentText::text() const
{
    QTextDocument *doc = m_document ? m_document->textDocument() : nullptr;
    if (!doc)
        return {};
    QString raw = doc->toRawText();
    raw.replace(QChar::ParagraphSeparator, QLatin1Char('\n'));
    return raw;
}
