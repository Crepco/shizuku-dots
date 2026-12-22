import QtQuick
import "../../" as Theme

// What every desktop clock shares. They are drawn for a 1080p screen; Settings
// shows them shrunk.
Item {
    property var now: new Date()
    readonly property int h12: now.getHours() % 12 || 12
    readonly property string mins: String(now.getMinutes()).padStart(2, "0")
    readonly property string half: now.getHours() >= 12 ? "PM" : "AM"
    readonly property string outside: Theme.Weather.ready ? Math.round(Theme.Weather.temp) + "° " + Theme.Weather.label : ""
}
