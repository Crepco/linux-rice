// Shizuku Quickshell — entry point
// Phase 1+2: bar
// Phase 3: notifications
// Phase 4: launcher
// Phase 5: lockscreen
// Phase 6: OSD

import QtQuick
import Quickshell
import "bar"
import "notif"
import "launcher"
import "lock"
import "osd"
import "controls"
import "wallpaper"
import "clipboard"
import "settings"
import "overview"
import "polkit"
import "modes"
import "notes"

ShellRoot {
    Background {}
    Picker {}
    Overview {}
    PolkitDialog {}
    ModeTransition {}
    Entrance {}
    Clipboard {}
    Notes {}
    Settings {}
    Bar {}
    PopupList {}
    Launcher {}
    LockScreen {}
    Osd {}
    ControlPanels {}
}
