// The Going / Maybe / No answer of the RSVP bar: the kit's segmented control (the mock's SegmentedControl), the chosen answer raised on its thumb.
import QtQuick
import qs.settings

Item {
    id: chips

    property string response
    // An answer pressed while it is on its way.
    property string pending

    signal answer(string response)

    width: seg.implicitWidth
    height: seg.implicitHeight

    Segmented {
        id: seg

        label: qsTrId("calendar.answerChips.yourAnswer")
        current: chips.pending || chips.response
        options: [["accepted", qsTrId("calendar.answerChips.going")], ["tentative", qsTrId("calendar.answerChips.maybe")], ["declined", qsTrId("calendar.answerChips.no")]]
        onPicked: value => chips.answer(value)
    }
}
