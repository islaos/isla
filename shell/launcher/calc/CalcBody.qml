// The launcher's calculator mode (= first): the result block for the query, or what to type when there is none.
import QtQuick
import qs.launcher.parts
import qs.services.clipboard
import qs.services.launcher
import qs.control.states
import qs.services.state

// The query goes to Calculator on every change (it waits for a pause in
// typing). The block shows the latest answer, and keeps it while the next
// one computes; a query qalc cannot read (or one it is never given)
// says so once its run is back. Enter copies the answer to the query on
// screen, at once or once it is back (the loading bar meanwhile), then
// closes the launcher.
LauncherBody {
    id: body

    readonly property bool hasResult: Calculator.result !== ""
    // The hint stays while the first answer computes, so the island never
    // shrinks to the bare field between it and the result.
    readonly property string noteText: Calculator.failed && Calculator.asked === query && query !== "" ? qsTrId("launcher.calcBody.nothingToCalculateIn").arg(query) : qsTrId("launcher.calcBody.typeASumOrA")
    contentHeight: hasResult ? block.implicitHeight : note.implicitHeight + (Calculator.waiting ? 12 : 0)

    function activate() {
        if (query !== "")
            Calculator.copy(query, result => Clipboard.copyText(result, () => IslaState.closeLauncher()));
    }

    onQueryChanged: Calculator.ask(query)
    Component.onCompleted: Calculator.ask(query)
    Component.onDestruction: Calculator.ask("")

    CalcBlock {
        id: block

        width: parent.width
        visible: body.hasResult
        onClicked: body.activate()
    }

    Note {
        id: note

        width: parent.width
        visible: !body.hasResult && body.noteText !== ""
        text: body.noteText
    }

    LoadingBar {
        x: 12
        y: note.implicitHeight + 4
        width: parent.width - 24
        visible: !body.hasResult && Calculator.waiting
        label: qsTrId("launcher.calcBody.calculating")
    }
}
