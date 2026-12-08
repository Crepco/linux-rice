// Lockscreen — Wayland session-lock + PAM auth
// Shizuku palette: peach hour, cream minute
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../" as Theme

Scope {
    id: root

    property bool locked: false
    onLockedChanged: Theme.Shizuku.locked = locked
    property string input_: ""
    property string status: ""
    property bool authError: false
    property bool pamReady: false  // true once PAM has prompted
    signal clearRequested()

    function lock() {
        if (locked) return
        input_ = ""; status = ""; authError = false; pamReady = false
        locked = true
        Qt.callLater(() => pam.active = true)
    }

    function unlock() {
        locked = false
        pam.active = false
    }

    function submit() {
        if (!pamReady || input_.length === 0) return
        status = "checking…"
        pam.respond(input_)
        pamReady = false  // wait for next prompt
    }

    IpcHandler {
        target: "lock"
        function activate(): void { root.lock() }
        // Look at the design without locking anything: qs ipc call lock preview
        function preview(): void { root.previewOn = !root.previewOn }
    }

    PamContext {
        id: pam
        config: "system-auth"
        active: false

        onPamMessage: {
            // PAM asked us something; if it needs a response we're ready to send one
            if (responseRequired) root.pamReady = true
        }

        onCompleted: (result) => {
            if (result === PamResult.Success) {
                root.status = ""
                root.input_ = ""
                root.unlock()
            } else {
                root.authError = true
                root.status = "wrong"
                root.clearRequested()   // also clears input_; stale text would prefix the next attempt
                resetTimer.start()
            }
        }

        onError: (err) => {
            root.authError = true
            root.status = "auth error"
            root.clearRequested()
            resetTimer.start()
        }
    }

    Timer {
        id: resetTimer
        interval: 1200
        onTriggered: {
            root.status = ""
            root.authError = false
            // Restart PAM for another attempt
            pam.active = false
            Qt.callLater(() => pam.active = true)
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: root.locked

        WlSessionLockSurface {
            color: "#000000"
            LockContent { ctx: root }
        }
    }

    // ── Preview (no session lock, no PAM) ──
    property bool previewOn: false
    QtObject {
        id: fakeCtx
        property string input_: ""
        property string status: ""
        property bool authError: false
        signal clearRequested()
        function submit() {
            if (!input_) return
            status = "checking…"
            fakeTimer.start()
        }
    }
    Timer {
        id: fakeTimer
        interval: 700
        onTriggered: { fakeCtx.status = "wrong"; fakeCtx.authError = true; fakeCtx.clearRequested() }
    }
    LazyLoader {
        active: root.previewOn
        PanelWindow {
            screen: Quickshell.screens[0]
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell-lockpreview"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "#000000"
            LockContent { ctx: fakeCtx; preview: true; onExitPreview: root.previewOn = false }
        }
    }
}
