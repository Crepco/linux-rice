pragma Singleton
import QtQuick
import Quickshell

// Notification history (survives popups being dismissed). Fed by
// notif/PopupList.qml, read by the lock screen.
Singleton {
    id: root
    property var list: []   // newest first: { app, icon, summary, body, time }
    readonly property int count: list.length
    property real now: Date.now()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = Date.now() }

    function push(n) {
        const icon = n.appIcon ? (n.appIcon.startsWith("/") || n.appIcon.startsWith("file:")
                                  ? n.appIcon : Quickshell.iconPath(n.appIcon, true)) : ""
        const e = { app: n.appName || "Notification", icon: icon || "", summary: n.summary || "",
                    body: (n.body || "").replace(/<[^>]*>/g, ""), time: Date.now() }
        now = Date.now()
        list = [e].concat(list).slice(0, 100)
    }
    function clear() { list = [] }

    // grouped by app, newest group first
    readonly property var groups: {
        const map = {}, order = []
        for (const e of list) {
            if (!map[e.app]) { map[e.app] = { app: e.app, icon: e.icon, items: [] }; order.push(e.app) }
            map[e.app].items.push(e)
        }
        return order.map(a => map[a])
    }

    function ago(t) {
        const s = Math.max(0, (root.now - t) / 1000)
        return s < 60 ? "now" : s < 3600 ? Math.floor(s / 60) + "m" : s < 86400 ? Math.floor(s / 3600) + "h" : Math.floor(s / 86400) + "d"
    }
}
