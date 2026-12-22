import QtQuick
import "../" as Theme

// The sky over Hyderabad right now, or at `hour` when one is picked. Soft on
// purpose: the wallpaper's accent runs through every colour.
ShaderEffect {
    id: root
    property var at: null                  // an entry of Weather.hours, or null for now
    property real detail: 1                // 1 = drawn for a pane about 240 px tall
    property bool running: true

    readonly property int code: at?.code ?? Theme.Weather.code
    readonly property real hourOf: at ? at.date.getHours() + at.date.getMinutes() / 60 : clock.h
    readonly property real rise: Theme.Weather.sunrise
    readonly property real set: Theme.Weather.sunset
    // height of the sun: 1 at noon, 0 on the horizon, -1 at midnight
    readonly property real alt: hourOf >= rise && hourOf <= set
        ? Math.sin(Math.PI * (hourOf - rise) / (set - rise))
        : -Math.sin(Math.PI * ((hourOf < rise ? hourOf + 24 : hourOf) - set) / (24 - set + rise))
    // how far along its way across the sky the sun (or the moon) is
    readonly property real along: hourOf >= rise && hourOf <= set
        ? (hourOf - rise) / (set - rise) : ((hourOf < rise ? hourOf + 24 : hourOf) - set) / (24 - set + rise)

    QtObject { id: clock; property real h: 12 }
    Timer {
        interval: 60000; repeat: true; triggeredOnStart: true; running: root.visible
        onTriggered: { const d = new Date(); clock.h = d.getHours() + d.getMinutes() / 60 }
    }

    function mix(a, b, t) { t = Math.max(0, Math.min(1, t)); return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
    function pick(nightC, duskC, dayC) {
        const a = alt
        const c = a > 0 ? mix(duskC, dayC, a / 0.42) : mix(duskC, nightC, -a / 0.32)
        return c
    }
    readonly property color grey: pick(Qt.color("#23232f"), Qt.color("#6d6474"), Qt.color("#8d95a1"))
    readonly property real gloom: Math.max(cloud * 0.62, rain * 0.8)

    property real time: 0
    property real aspect: width / Math.max(1, height)
    property real zoom: detail
    property real night: Math.max(0, Math.min(1, -alt * 3 + 0.12))
    property real cloud: code === 0 ? 0 : code === 1 ? 0.22 : code === 2 ? 0.46 : code === 3 ? 0.82 : code <= 48 ? 0.7 : 0.94
    property real rain: code >= 95 ? 1 : code >= 80 && code <= 82 ? 0.9 : code >= 61 && code <= 67 ? 0.8 : code >= 51 && code <= 57 ? 0.4 : 0
    property real snow: (code >= 71 && code <= 77) || code === 85 || code === 86 ? 1 : 0
    property real fog: code >= 45 && code <= 48 ? 0.9 : 0
    property real flash: 0
    property point orb: Qt.point(0.14 + 0.72 * along, 0.62 - 0.40 * Math.sin(Math.PI * along))
    property color skyTop: mix(mix(pick(Qt.color("#12152a"), Qt.color("#43436c"), Qt.color("#5f86ae")), grey, gloom), Theme.Shizuku.peach, 0.05)
    property color skyBottom: mix(mix(pick(Qt.color("#33334f"), Qt.color("#cf9487"), Qt.color("#b6c9d6")), grey, gloom), Theme.Shizuku.peach, 0.14)
    property color puff: mix(pick(Qt.color("#74728f"), Qt.color("#d7aca3"), Qt.color("#dfe5ea")), Qt.lighter(grey, 1.7), gloom * 0.55)
    property color orbCol: night > 0.5 ? "#e9e6da" : mix(Qt.color("#f3b98d"), Qt.color("#f8e6b8"), alt)

    Behavior on night { NumberAnimation { duration: 420 } }
    Behavior on cloud { NumberAnimation { duration: 420 } }
    Behavior on rain { NumberAnimation { duration: 420 } }
    Behavior on snow { NumberAnimation { duration: 420 } }
    Behavior on fog { NumberAnimation { duration: 420 } }
    Behavior on skyTop { ColorAnimation { duration: 420 } }
    Behavior on skyBottom { ColorAnimation { duration: 420 } }
    Behavior on puff { ColorAnimation { duration: 420 } }

    fragmentShader: Qt.resolvedUrl("sky.frag.qsb")

    // 30 fps is plenty for clouds
    Timer {
        interval: 33; repeat: true
        running: root.running && root.visible && !Theme.Prefs.saver
        onTriggered: root.time = (root.time + 0.033) % 3600
    }
    SequentialAnimation on flash {
        running: root.code >= 95 && root.visible && root.running && !Theme.Prefs.saver
        loops: Animation.Infinite
        PauseAnimation { duration: 5200 }
        NumberAnimation { to: 0.55; duration: 50 }
        NumberAnimation { to: 0.08; duration: 90 }
        NumberAnimation { to: 0.42; duration: 40 }
        NumberAnimation { to: 0; duration: 520; easing.type: Easing.OutQuad }
    }
}
