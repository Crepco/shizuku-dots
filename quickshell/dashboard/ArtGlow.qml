import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import "../" as Theme

// The album art as light: a tiny copy, blurred until only its colours are left,
// under a veil of the theme background so text on top stays readable.
ClippingRectangle {
    id: root
    property real strength: 0.55
    radius: 12
    color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.45)
    border.width: 1
    border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)

    Image {
        id: art
        anchors.fill: parent
        source: Theme.Media.art
        sourceSize.width: 64
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: art
        blurEnabled: true
        blur: 1; blurMax: 64; blurMultiplier: 1.5
        autoPaddingEnabled: false
        opacity: art.status === Image.Ready ? root.strength : 0
        Behavior on opacity { NumberAnimation { duration: 320 } }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.30) }
            GradientStop { position: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.68) }
        }
    }
}
