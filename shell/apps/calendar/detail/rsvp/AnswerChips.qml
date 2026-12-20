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

        label: "Your answer"
        current: chips.pending || chips.response
        options: [["accepted", "Going"], ["tentative", "Maybe"], ["declined", "No"]]
        onPicked: value => chips.answer(value)
    }
}
