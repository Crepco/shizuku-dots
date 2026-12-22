import QtQuick
import "../" as Theme

// Something drifting over the empty desktop. "sky" follows the real weather, so
// most days it is nothing at all. Settings → Desktop.
ShaderEffect {
    id: root
    property string mood: Theme.Prefs.get("shell", "mood", "sky")
    property bool active: true
    readonly property int code: Theme.Weather.code
    readonly property string falling: mood !== "sky" ? mood
        : !Theme.Weather.ready ? "" : (code >= 71 && code <= 77) || code === 85 || code === 86 ? "snow" : code >= 51 ? "rain" : ""

    property int kind: ["", "rain", "snow", "petals", "fireflies"].indexOf(falling)
    property real time: 40
    property real aspect: width / Math.max(1, height)
    property color tint: Theme.Shizuku.peachHi
    property color tint2: Theme.Shizuku.cream
    readonly property bool on: active && kind > 0
    opacity: on ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 500 } }
    fragmentShader: Qt.resolvedUrl("air.frag.qsb")
    Timer { interval: 33; repeat: true; running: root.on && root.visible && !Theme.Prefs.saver; onTriggered: root.time = (root.time + 0.033) % 7200 }
}
