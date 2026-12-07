pragma Singleton
import QtQuick
import Quickshell.Hyprland

// Shared open-state for the bar islands / popups.
//   open: "" | "cc" | "monitors" | "clock" | "launcher" | "power"
//   page: control-center sub page — "main" | "wifi" | "bluetooth" | "monitors"
//   screen: monitor the island opened on (focused monitor at open time)
QtObject {
    property string open: ""
    property string page: "main"
    property string screen: ""
    property int dashTab: 0           // clock dashboard: 0 dashboard, 1 media, 2 performance, 3 controls

    property bool dnd: false
    property bool nightLight: false

    function _resolve(name) {
        switch (name) {
            // the control center lives in the middle island's "Controls" tab
            case "wifi":       return { open: "clock", page: "wifi", tab: 3 }
            case "bluetooth":  return { open: "clock", page: "bluetooth", tab: 3 }
            case "monitors":   return { open: "clock", page: "monitors", tab: 3 }
            case "system": case "cc": case "volume": case "brightness": case "controls":
                               return { open: "clock", page: "main", tab: 3 }
            case "dashboard":   return { open: "clock", page: "main", tab: 0 }
            case "media":       return { open: "clock", page: "main", tab: 1 }
            case "performance": return { open: "clock", page: "main", tab: 2 }
            default:           return { open: name, page: "main" }
        }
    }

    function _set(r) {
        if (open === "") screen = Hyprland.focusedMonitor?.name ?? ""
        if (r.tab !== undefined) dashTab = r.tab
        page = r.page; open = r.open
    }
    function toggle(name) {
        const r = _resolve(name)
        if (open === r.open && page === r.page
            && (r.tab === undefined || r.tab === dashTab)) close()
        else _set(r)
    }
    function show(name) { _set(_resolve(name)) }
    function go(p)      { page = p }
    function close()    { open = ""; page = "main" }
}
