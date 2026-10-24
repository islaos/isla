// LineHeight: gives every block of a TextEdit's document a proportional line height, which QML's TextEdit has no property for.
#pragma once

#include <QtCore/qobject.h>
#include <QtCore/qpointer.h>
#include <QtGui/qtextdocument.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquicktextdocument.h>

// `document` is a TextEdit's `textDocument`; `percent` its line height
// (QTextBlockFormat::ProportionalHeight, 160 for CSS's 1.6). Only the
// blocks' formats change, never their text: toPlainText() and the
// TextEdit's `text` stay byte for byte what was typed or set. New blocks
// inherit the format of the one they split from (Enter, a paste), so
// editing needs nothing; a block that lacks it (the document was set
// anew, its first block) is given it outside the undo history, and only
// while the history is empty, so undo, redo and the cursor never see a
// change of their own. With history, the format joins the edit that
// made the block.
class LineHeight : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QQuickTextDocument *document READ document WRITE setDocument NOTIFY documentChanged)
    Q_PROPERTY(qreal percent READ percent WRITE setPercent NOTIFY percentChanged)

public:
    explicit LineHeight(QObject *parent = nullptr);

    QQuickTextDocument *document() const { return m_document; }
    void setDocument(QQuickTextDocument *document);
    qreal percent() const { return m_percent; }
    void setPercent(qreal percent);

signals:
    void documentChanged();
    void percentChanged();

private:
    void schedule();
    void apply();
    bool needed(QTextDocument *doc) const;

    QPointer<QQuickTextDocument> m_document;
    QPointer<QTextDocument> m_text;
    QMetaObject::Connection m_changed;
    qreal m_percent = 160;
    bool m_scheduled = false;
};
