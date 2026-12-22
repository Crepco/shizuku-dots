import QtQuick
import "." as Theme

// One tiny dancer, standing on this item's bottom edge. `size` is the height of
// a 128 px picture, so the crew keeps its proportions. She hops with her part of
// the music; click for a jump.
Item {
    id: root
    property string who: ""
    property real size: 96
    property int band: 1                // which part of the spectrum lifts her
    property real hop: 12               // how high, in px
    property bool flip: false
    property bool playful: true
    property bool shadow: false
    property bool shown: true           // lets a parent wave her in and out
    signal clicked()

    readonly property var me: Theme.Crew.find(who)
    readonly property real k: size / 128 * (me?.scale ?? 1)      // scale: a picture drawn smaller than the rest
    implicitWidth: me ? me.w * k : size
    implicitHeight: me ? me.h * k : size

    readonly property bool live: visible && Theme.Crew.on && me !== null
    property bool counted: false
    function count(on) { if (on !== counted) { counted = on; Theme.Crew.watching += on ? 1 : -1 } }
    onLiveChanged: count(live)
    Component.onCompleted: count(live)
    Component.onDestruction: count(false)

    opacity: shown && Theme.Crew.on && me !== null ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 180 } }

    readonly property real lift: Theme.Crew.beat ? Theme.Beat.at(band) * hop : 0
    property real leap: 0
    function jump() { leapAnim.restart() }
    SequentialAnimation {
        id: leapAnim
        NumberAnimation { target: root; property: "leap"; to: root.size * 0.45; duration: 170; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "leap"; to: 0; duration: 420; easing.type: Easing.OutBounce }
    }

    Rectangle {
        visible: root.shadow
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -height / 2 }
        width: root.width * 0.5 * (1 - (root.lift + root.leap) / (root.size * 2)); height: 7; radius: 3.5
        color: Qt.rgba(0, 0, 0, 0.28)
    }
    AnimatedSprite {
        id: sprite
        width: root.width; height: root.height
        y: -root.lift - root.leap
        source: root.live ? Qt.resolvedUrl("assets/dancers/" + (root.me.file ?? root.me.name + ".png")) : ""
        frameWidth: root.me?.w ?? 1
        frameHeight: root.me?.h ?? 1
        frameCount: root.me?.frames ?? 1
        interpolate: false
        paused: true
        currentFrame: {
            const m = root.me
            if (!m || !root.live) return 0
            const t = Theme.Crew.tick
            return m.steps ? m.steps[t % m.steps.length] : t % m.frames
        }
        transform: Scale { origin.x: sprite.width / 2; xScale: root.flip ? -1 : 1 }
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.playful
        visible: root.playful
        cursorShape: Qt.PointingHandCursor
        onClicked: { root.jump(); root.clicked() }
    }
}
