// LineHeight: gives every block of a TextEdit's document a proportional line height, outside the undo history.
#include "lineheight.h"

#include <QtCore/qmetaobject.h>
#include <QtGui/qtextcursor.h>
#include <QtGui/qtextdocument.h>
#include <QtGui/qtextformat.h>
#include <QtGui/qtextobject.h>
#include <QtQuick/qquicktextdocument.h>

LineHeight::LineHeight(QObject *parent) : QObject(parent) {}

void LineHeight::setDocument(QQuickTextDocument *document)
{
    if (m_document == document)
        return;
    if (m_changed)
        disconnect(m_changed);
    m_document = document;
    m_text = document ? document->textDocument() : nullptr;
    if (m_text)
        m_changed = connect(m_text, &QTextDocument::contentsChanged, this, &LineHeight::schedule);
    emit documentChanged();
    schedule();
}

void LineHeight::setPercent(qreal percent)
{
    if (qFuzzyCompare(m_percent, percent))
        return;
    m_percent = percent;
    emit percentChanged();
    schedule();
}

// Out of the change that asked for it: a format set inside
// contentsChanged would land inside the TextEdit's own edit.
void LineHeight::schedule()
{
    if (m_scheduled || !m_text || !needed(m_text))
        return;
    m_scheduled = true;
    QMetaObject::invokeMethod(this, &LineHeight::apply, Qt::QueuedConnection);
}

bool LineHeight::needed(QTextDocument *doc) const
{
    for (QTextBlock b = doc->begin(); b.isValid(); b = b.next()) {
        const QTextBlockFormat f = b.blockFormat();
        if (f.lineHeightType() != QTextBlockFormat::ProportionalHeight || !qFuzzyCompare(f.lineHeight(), m_percent))
            return true;
    }
    return false;
}

void LineHeight::apply()
{
    m_scheduled = false;
    QTextDocument *doc = m_text;
    if (!doc || !needed(doc))
        return;
    QTextBlockFormat format;
    format.setLineHeight(m_percent, QTextBlockFormat::ProportionalHeight);
    QTextCursor cursor(doc);
    const bool fresh = !doc->isUndoAvailable() && !doc->isRedoAvailable();
    // No history yet (a document just set): the format is not an edit,
    // so it stays out of it. With history, it joins the last edit.
    if (fresh) {
        doc->setUndoRedoEnabled(false);
        cursor.select(QTextCursor::Document);
        cursor.mergeBlockFormat(format);
        doc->setUndoRedoEnabled(true);
    } else {
        cursor.joinPreviousEditBlock();
        cursor.select(QTextCursor::Document);
        cursor.mergeBlockFormat(format);
        cursor.endEditBlock();
    }
}
