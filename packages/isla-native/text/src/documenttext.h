// DocumentText: a TextEdit's document as its raw text, with no character folded the way TextEdit's `text` folds them.
#pragma once

#include <QtCore/qobject.h>
#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquicktextdocument.h>

// `document` is a TextEdit's `textDocument`; text() is its characters as
// typed or set, blocks joined by "\n". TextEdit's `text` (toPlainText)
// turns a no-break space into a space and a line separator (U+2028) into
// "\n"; this keeps both (toRawText, with the paragraph separators between
// blocks made "\n"), so a note saved from it changes only where it was
// edited.
class DocumentText : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QQuickTextDocument *document READ document WRITE setDocument NOTIFY documentChanged)

public:
    explicit DocumentText(QObject *parent = nullptr) : QObject(parent) {}

    QQuickTextDocument *document() const { return m_document; }
    void setDocument(QQuickTextDocument *document);

    Q_INVOKABLE QString text() const;

signals:
    void documentChanged();

private:
    QPointer<QQuickTextDocument> m_document;
};
