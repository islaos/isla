// Report rate: the rates the mouse lists, in hertz.
import QtQuick
import qs.control.display
import qs.services.state
import qs.settings

InfoRow {
    id: row

    required property var device
    property bool focused: false
    readonly property var control: device?.controls.reportRate ?? null
    // 0 without a value.
    readonly property int hz: parseInt((control?.value ?? "").slice(2), 10) || 0

    function adjust(dir) {
        seg.move(dir);
    }

    function label(choice) {
        const hz = parseInt(choice.slice(2), 10);
        return hz >= 1000 ? hz / 1000 + "k" : String(hz); // i18n: not text
    }

    title: qsTrId("settings.mousePage.reportRate")
    sub: hz >= 4000 ? qsTrId("settings.mousePage.highRatesUseMore") : qsTrId("settings.mousePage.howOftenItReports")
    wraps: true
    wrapsSub: true

    Row {
        spacing: 8

        Segmented {
            id: seg

            label: qsTrId("settings.mousePage.reportRateInHertz")
            options: (row.control?.choices ?? []).map(c => [c, row.label(c)])
            current: row.control?.value
            tight: row.width < 500
            focused: row.focused
            activeFocusOnTab: false
            onPicked: value => row.device.set("reportRate", value)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Hz" // i18n: not text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
