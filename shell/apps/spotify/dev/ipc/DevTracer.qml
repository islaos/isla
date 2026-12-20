// Records the island body, the flying cover and the lyrics scroll every frame for the dev IPC `trace` call.
import QtQuick

FrameAnimation {
    id: tracer

    property Item view: null
    property var samples: []
    property real until: 0
    property real t: 0

    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (let i = 0; i < item.children.length; i++) {
            const hit = find(item.children[i], name);
            if (hit)
                return hit;
        }
        return null;
    }

    onTriggered: {
        t += frameTime * 1000;
        let body = tracer.view;
        while (body && !body.clip)
            body = body.parent;
        const art = find(tracer.view, "flyingCoverArt");
        const lyr = find(tracer.view, "lyricsContent");
        const scale = art && art.transform.length ? art.transform[0].xScale : 1;
        samples.push([Math.round(t), body ? Math.round(body.width) : 0, body ? Math.round(body.height) : 0, art ? Math.round(art.x) : null, art ? Math.round(art.y) : null, art ? Math.round(72 * scale) : null, lyr ? Math.round(lyr.y) : null]);
        if (t >= until)
            running = false;
    }
}
