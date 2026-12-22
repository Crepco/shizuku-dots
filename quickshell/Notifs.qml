pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "." as Theme

// The notification server, and the history (survives popups being dismissed) read
// by the inbox and the lock screen. Popups draw `live`: notif/PopupList.qml, sora/Toasts.qml, tsukue/Cards.qml.
Singleton {
    id: root
    readonly property var live: server.trackedNotifications
    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        imageSupported: true
        actionsSupported: true
        inlineReplySupported: Theme.Rice.tsukue      // the only one with somewhere to type (tsukue/Cards.qml)
        persistenceSupported: true
        onNotification: (notif) => { notif.tracked = true; root.push(notif) }
    }

    // browsers put the site's address on a line of its own above the message; the words matter more
    function words(body) {
        const cut = String(body ?? "").replace(/^\s*(<a [^>]*>[^<]*<\/a>|(https?:\/\/)?[\w-]+(\.[\w-]+)+)\s*\n\s*/, "")
        return cut.trim() === "" ? String(body ?? "") : cut
    }
    property var list: []   // newest first: { app, icon, summary, body, time }
    readonly property int count: list.length
    property real now: Date.now()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = Date.now() }

    function push(n) {
        // what the app says, else a guess from its name (as on the popup)
        const named = n.appIcon || DesktopEntries.heuristicLookup(n.appName ?? "")?.icon || ""
        const icon = (n.image ?? "").startsWith("image://icon/") ? n.image
            : named.startsWith("/") || named.startsWith("file:") ? named : named ? Quickshell.iconPath(named, true) : ""
        const e = { app: n.appName || "Notification", icon: icon || "", summary: n.summary || "",
                    body: (n.body || "").replace(/<[^>]*>/g, ""), time: Date.now(), id: _next++ }
        _add(e)
    }
    // something the shell itself has to say: goes to the inbox only
    function note(app, summary, body, glyph) {
        _add({ app: app, icon: "", glyph: glyph || "", summary: summary, body: body, time: Date.now(), id: _next++ })
    }
    property int _next: 1
    function _add(e) {
        now = Date.now()
        list = [e].concat(list).slice(0, 100)
        if (Theme.Controls.open !== "inbox") unread++
    }
    function clear() { list = []; unread = 0 }
    function remove(id) { list = list.filter(e => e.id !== id) }
    function removeApp(app) { list = list.filter(e => e.app !== app) }

    // what came in since the inbox was last open
    property int unread: 0
    Connections { target: Theme.Controls; function onOpenChanged() { if (Theme.Controls.open === "inbox") root.unread = 0 } }

    // grouped by app, newest group first
    readonly property var groups: {
        const map = {}, order = []
        for (const e of list) {
            if (!map[e.app]) { map[e.app] = { app: e.app, icon: e.icon, glyph: e.glyph ?? "", items: [] }; order.push(e.app) }
            map[e.app].items.push(e)
        }
        return order.map(a => map[a])
    }

    function ago(t) {
        const s = Math.max(0, (root.now - t) / 1000)
        return s < 60 ? "now" : s < 3600 ? Math.floor(s / 60) + "m" : s < 86400 ? Math.floor(s / 3600) + "h" : Math.floor(s / 86400) + "d"
    }
}
