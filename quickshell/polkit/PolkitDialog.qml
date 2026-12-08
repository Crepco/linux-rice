// Polkit agent: Shizuku draws the "an app wants admin rights" password prompt
// (pamac, gparted, pkexec, system settings…) instead of hyprpolkitagent.
// Full-screen and on top of everything, styled like the lock screen.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Polkit
import "../" as Theme

Scope {
    id: root

    PolkitAgent { id: agent }

    // only one agent can be registered: if Shizuku couldn't be it, make sure
    // hyprpolkitagent is, so apps can still ask for a password
    Timer {
        interval: 5000; running: true
        onTriggered: if (!agent.isRegistered) {
            console.warn("polkit: Shizuku agent not registered, starting hyprpolkitagent")
            Quickshell.execDetached(["systemctl", "--user", "start", "hyprpolkitagent"])
        }
    }

    readonly property var flow: agent.flow
    readonly property bool showing: agent.isActive && flow !== null

    LazyLoader {
        active: root.showing
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-polkit"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            readonly property var flow: root.flow
            readonly property bool waiting: flow && !flow.isResponseRequired && !flow.isCompleted
            readonly property bool wrong: flow?.supplementaryIsError ?? false
            property bool reveal: false
            property bool details: false

            // the app asking, best guess: the icon polkit gives, else the action's vendor prefix
            readonly property string appIcon: flow?.iconName || "dialog-password"
            readonly property string actionId: flow?.actionId ?? ""

            function submit() {
                if (!flow || !flow.isResponseRequired || field.text.length === 0) return
                flow.submit(field.text)
                field.text = ""
            }
            function cancel() { flow?.cancelAuthenticationRequest() }

            Connections {
                target: win.flow
                function onAuthenticationFailed() { shake.restart(); field.forceActiveFocus() }
                function onIsResponseRequiredChanged() { if (win.flow?.isResponseRequired) field.forceActiveFocus() }
            }

            property real intro: 0
            Component.onCompleted: { introAnim.start(); field.forceActiveFocus() }
            NumberAnimation { id: introAnim; target: win; property: "intro"; from: 0; to: 1; duration: 320; easing.type: Easing.OutCubic }

            Rectangle {
                anchors.fill: parent
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.72 * win.intro)
            }
            MouseArea { anchors.fill: parent; onClicked: field.forceActiveFocus() }

            Rectangle {
                id: card
                anchors.centerIn: parent
                anchors.verticalCenterOffset: (1 - win.intro) * 30
                opacity: win.intro
                width: 420
                height: col.implicitHeight + 56
                radius: 22
                color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.94)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.18)

                transform: Translate { id: shakeT }
                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: shakeT; property: "x"; to: -12; duration: 50 }
                    NumberAnimation { target: shakeT; property: "x"; to: 10; duration: 60 }
                    NumberAnimation { target: shakeT; property: "x"; to: -7; duration: 60 }
                    NumberAnimation { target: shakeT; property: "x"; to: 4; duration: 60 }
                    NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 60 }
                }

                ColumnLayout {
                    id: col
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 28 }
                    spacing: 14

                    // app icon with a shield badge
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 72; implicitHeight: 72
                        Rectangle {
                            anchors.fill: parent
                            radius: 20
                            color: Theme.Shizuku.surface
                            IconImage {
                                anchors.centerIn: parent
                                implicitSize: 44
                                source: Quickshell.iconPath(win.appIcon, "dialog-password")
                            }
                        }
                        Rectangle {
                            anchors.right: parent.right; anchors.bottom: parent.bottom
                            anchors.margins: -6
                            width: 28; height: 28; radius: 9
                            color: Theme.Shizuku.peach
                            border.width: 3; border.color: Theme.Shizuku.surfaceAlt
                            Text {
                                anchors.centerIn: parent
                                text: "\u{F0483}"   // shield-lock
                                color: Theme.Shizuku.bg
                                font.family: Theme.Fonts.family
                                font.pixelSize: 14
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "Authentication required"
                        color: Theme.Shizuku.fg
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeMd + 3
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: win.flow?.message ?? ""
                        color: Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm + 1
                        lineHeight: 1.15
                    }

                    // password
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.preferredHeight: 46
                        radius: 14
                        color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.6)
                        border.width: 1
                        border.color: win.wrong ? Theme.Shizuku.rose
                                    : field.activeFocus ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.6)
                                    : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
                        Behavior on border.color { ColorAnimation { duration: 180 } }

                        Text {
                            id: lockGlyph
                            anchors.left: parent.left; anchors.leftMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u{F033E}"
                            color: win.wrong ? Theme.Shizuku.rose : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: 15
                        }
                        TextInput {
                            id: field
                            anchors { left: lockGlyph.right; right: eye.left; leftMargin: 12; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeMd
                            echoMode: win.reveal || (win.flow?.responseVisible ?? false) ? TextInput.Normal : TextInput.Password
                            passwordCharacter: "•"
                            clip: true
                            enabled: !win.waiting
                            Keys.onReturnPressed: win.submit()
                            Keys.onEnterPressed: win.submit()
                            Keys.onEscapePressed: win.cancel()
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: parent.text === ""
                                text: win.waiting ? "Checking…"
                                    : win.wrong ? (win.flow?.supplementaryMessage || "Wrong password, try again")
                                    : (win.flow?.inputPrompt || "Password").replace(/:\s*$/, "")
                                color: win.wrong ? Theme.Shizuku.rose : Theme.Shizuku.muted
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeSm + 1
                                elide: Text.ElideRight
                                width: field.width
                            }
                        }
                        // show password
                        Text {
                            id: eye
                            anchors.right: parent.right; anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: win.reveal ? "\u{F0208}" : "\u{F0209}"
                            color: win.reveal ? Theme.Shizuku.peach : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: 16
                            MouseArea {
                                anchors.fill: parent; anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { win.reveal = !win.reveal; field.forceActiveFocus() }
                            }
                        }
                    }

                    // non-error info from PAM (e.g. "touch your security key")
                    Text {
                        Layout.fillWidth: true
                        visible: !win.wrong && (win.flow?.supplementaryMessage ?? "") !== ""
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: win.flow?.supplementaryMessage ?? ""
                        color: Theme.Shizuku.cream
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm
                    }

                    // buttons
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 10
                        Btn { Layout.fillWidth: true; label: "Cancel"; onTapped: win.cancel() }
                        Btn {
                            Layout.fillWidth: true
                            primary: true
                            label: win.waiting ? "Checking…" : "Authenticate"
                            onTapped: win.submit()
                        }
                    }

                    // details: which action is being asked for
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        visible: win.actionId !== ""
                        text: (win.details ? "\u{F0143} " : "\u{F0140} ") + "Details"
                        color: Theme.Shizuku.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm
                        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: win.details = !win.details }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: win.details
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WrapAnywhere
                        text: win.actionId
                        color: Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm - 1
                    }
                }
            }
        }
    }

    component Btn: Rectangle {
        id: b
        property string label: ""
        property bool primary: false
        signal tapped()
        implicitHeight: 40
        radius: 12
        color: primary ? (bma.containsMouse ? Theme.Shizuku.peachHi : Theme.Shizuku.peach)
                       : (bma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06))
        scale: bma.pressed ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            anchors.centerIn: parent
            text: b.label
            color: b.primary ? Theme.Shizuku.bg : Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm + 1
            font.weight: b.primary ? Font.DemiBold : Font.Medium
        }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.tapped() }
    }
}
