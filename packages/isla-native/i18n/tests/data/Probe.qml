// translatortest's probe: text in a binding, in a .js library, and a plural.
import QtQml
import Isla.I18n
import "words.js" as Words

QtObject {
    property Translator translator: Translator {
        catalogDir: catalogs // qmllint disable unqualified
        language: "en"
    }
    property int count: 2
    readonly property string plain: qsTr("Hello")
    readonly property string scripted: Words.bye()
    readonly property string plural: qsTr("%n file(s)", "", count)
}
