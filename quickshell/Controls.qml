pragma Singleton
import QtQuick

// Shared open-state for the bar popups.
//   open: "" | "cc" | "clock" | "power" | "monitors"
//   page: control-center sub page — "main" | "wifi" | "bluetooth"
// Legacy names (system / wifi / bluetooth / volume / brightness) map onto the CC.
QtObject {
    property string open: ""
    property string page: "main"

    property bool dnd: false          // do-not-disturb: hides notification popups
    property bool nightLight: false   // hyprsunset running

    function _resolve(name) {
        switch (name) {
            case "wifi":       return { open: "cc", page: "wifi" }
            case "bluetooth":  return { open: "cc", page: "bluetooth" }
            case "system": case "cc": case "volume": case "brightness":
                               return { open: "cc", page: "main" }
            default:           return { open: name, page: "main" }
        }
    }

    function toggle(name) {
        const r = _resolve(name)
        if (open === r.open && (r.open !== "cc" || page === r.page)) close()
        else { page = r.page; open = r.open }
    }
    function show(name) { const r = _resolve(name); page = r.page; open = r.open }
    function go(p)      { page = p }
    function close()    { open = ""; page = "main" }
}
