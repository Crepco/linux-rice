// Launcher IPC — the launcher itself lives in the left bar island (LauncherView).
//   qs ipc call launcher toggle|show|hide
import QtQuick
import Quickshell
import Quickshell.Io
import "../" as Theme

Scope {
    IpcHandler {
        target: "launcher"
        function toggle(): void { Theme.Controls.toggle("launcher") }
        function show(): void   { Theme.Controls.show("launcher") }
        function hide(): void   { Theme.Controls.close() }
    }
}
