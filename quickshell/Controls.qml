pragma Singleton
import QtQuick
import Quickshell.Hyprland

// Shared open-state for the bar islands / popups.
//   open: "" | "cc" | "monitors" | "clock" | "launcher" | "power"
//   page: control-center sub page — "main" | "wifi" | "bluetooth"
//   screen: monitor the island opened on (focused monitor at open time)
QtObject {
    property string open: ""
    property string page: "main"
    property string screen: ""

    property bool dnd: false
    property bool nightLight: false

    function _resolve(name) {
        switch (name) {
            case "wifi":       return { open: "cc", page: "wifi" }
            case "bluetooth":  return { open: "cc", page: "bluetooth" }
            case "system": case "cc": case "volume": case "brightness":
                               return { open: "cc", page: "main" }
            default:           return { open: name, page: "main" }
        }
    }

    function _set(r) {
        if (open === "") screen = Hyprland.focusedMonitor?.name ?? ""
        page = r.page; open = r.open
    }
    function toggle(name) {
        const r = _resolve(name)
        if (open === r.open && (r.open !== "cc" || page === r.page)) close()
        else _set(r)
    }
    function show(name) { _set(_resolve(name)) }
    function go(p)      { page = p }
    function close()    { open = ""; page = "main" }
}
