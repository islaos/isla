// What the result pane shows instead of rows: the skeleton while loading, the error, or the empty copy.
import QtQuick
import qs.apps.spotify
import qs.ui
import qs.apps.spotify.browse.results
import qs.apps.spotify.browse.results.kit
import qs.apps.spotify.kit

Item {
    id: panel

    required property ResultList pane

    SkeletonRows {
        width: parent.width
        visible: panel.pane.loading
        round: panel.pane.roundSkeleton
    }

    EmptyState {
        readonly property bool failed: panel.pane.error !== ""
        readonly property var copy: panel.pane.emptyCopy

        y: panel.pane.heroOnly ? 128 : 0
        width: parent.width
        height: parent.height - y
        visible: !panel.pane.loading && (failed || (copy !== null && (panel.pane.rows.length === 0 || panel.pane.heroOnly)))
        tone: failed ? "danger" : ""
        glyph: failed ? Icons.alert : copy ? Icons[copy.glyph] : Icons.info
        title: failed ? qsTrId("spotify.listStates.couldntLoadThisList") : copy ? copy.title : ""
        text: failed ? panel.pane.error : copy ? copy.text : ""
        actionText: failed ? qsTrId("spotify.listStates.tryAgain") : ""
        onAction: panel.pane.retry()
    }
}
