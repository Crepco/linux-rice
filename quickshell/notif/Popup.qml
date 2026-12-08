// One notification: a glass card (Hyprland blurs the wallpaper behind it).
// App icon (or the sender's picture with the app as a badge), summary, body,
// actions, and a hairline that counts down to auto-dismiss; hovering pauses it.
// Urgent notifications get a rose edge and stay until dismissed.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../" as Theme

Item {
    id: root
    required property var notif

    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property int timeout: notif?.expireTimeout > 0 ? notif.expireTimeout : 6000
    readonly property bool hovered: hover.hovered
    readonly property color accent: critical ? Theme.Shizuku.rose : Theme.Shizuku.peach

    // app icon: what the app says, else a desktop-entry guess from its name
    readonly property string appIconSrc: {
        if ((notif?.image ?? "").startsWith("image://icon/")) return notif.image
        const n = notif?.appIcon || DesktopEntries.heuristicLookup(notif?.appName ?? "")?.icon || ""
        if (!n) return ""
        return n.startsWith("/") || n.startsWith("file:") ? n : Quickshell.iconPath(n, true)
    }
    // a themed icon passed as the "image" is an icon, not a picture: don't crop it
    readonly property bool imageIsIcon: (notif?.image ?? "").startsWith("image://icon/")
    readonly property string imageSrc: imageIsIcon ? "" : (notif?.image ?? "")

    Layout.preferredWidth: 360
    implicitWidth: 360
    implicitHeight: card.height

    HoverHandler { id: hover }

    // slide in from the right
    property real enter: 0
    Component.onCompleted: enterAnim.start()
    NumberAnimation { id: enterAnim; target: root; property: "enter"; from: 0; to: 1; duration: 380; easing.type: Easing.OutQuint }

    // countdown (paused while hovered); urgent ones never expire
    property real remain: 1
    NumberAnimation on remain {
        running: !root.critical
        paused: running && root.hovered
        from: 1; to: 0
        duration: root.timeout
        onFinished: if (root.notif) root.notif.dismiss()
    }

    Rectangle {
        id: card
        width: parent.width
        height: body.implicitHeight + 30
        x: (1 - root.enter) * 60
        opacity: root.enter
        radius: 18
        color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.58)
        border.width: 1
        border.color: root.critical ? Theme.Shizuku.alpha(Theme.Shizuku.rose, 0.7)
                    : Theme.Shizuku.alpha(Theme.Shizuku.fg, root.hovered ? 0.16 : 0.09)
        Behavior on border.color { ColorAnimation { duration: 160 } }

        // a whisper of the accent from the left, so the glass isn't flat
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            opacity: 0.16
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: root.accent }
                GradientStop { position: 0.55; color: "transparent" }
            }
        }

        // click the card: the app's default action if it has one, else dismiss
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                const def = (root.notif?.actions ?? []).find(a => a.identifier === "default")
                if (def) def.invoke()
                else if (root.notif) root.notif.dismiss()
            }
        }

        RowLayout {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 12

            // ── icon / picture ──
            Item {
                Layout.alignment: Qt.AlignTop
                implicitWidth: 44; implicitHeight: 44

                ClippingRectangle {
                    anchors.fill: parent
                    radius: 13
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
                    Image {
                        id: pic
                        anchors.fill: parent
                        visible: root.imageSrc !== "" && status === Image.Ready
                        source: root.imageSrc
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 88
                        asynchronous: true
                    }
                    IconImage {
                        anchors.centerIn: parent
                        visible: !pic.visible && root.appIconSrc !== ""
                        implicitSize: 28
                        source: pic.visible ? "" : root.appIconSrc
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !pic.visible && root.appIconSrc === ""
                        text: root.critical ? "\u{F0026}" : "\u{F009A}"
                        color: root.accent
                        font.family: Theme.Fonts.mono
                        font.pixelSize: 22
                    }
                }
                // picture shown: the app rides along as a badge
                Rectangle {
                    visible: pic.visible && root.appIconSrc !== ""
                    anchors.right: parent.right; anchors.bottom: parent.bottom
                    anchors.margins: -4
                    width: 20; height: 20; radius: 7
                    color: Theme.Shizuku.surfaceAlt
                    IconImage { anchors.centerIn: parent; implicitSize: 14; source: parent.visible ? root.appIconSrc : "" }
                }
            }

            // ── text ──
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Text {
                        Layout.fillWidth: true
                        text: root.notif?.appName || "Notification"
                        color: root.accent
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                    // close: shows on hover
                    Rectangle {
                        implicitWidth: 22; implicitHeight: 22; radius: 11
                        opacity: root.hovered ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        color: xma.containsMouse ? Theme.Shizuku.alpha(root.accent, 0.25) : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                        Text {
                            anchors.centerIn: parent
                            text: "\u{F0156}"
                            color: xma.containsMouse ? root.accent : Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.mono
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: xma
                            anchors.fill: parent; anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.notif) root.notif.dismiss()
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.notif?.summary ?? ""
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeMd + 1
                    font.weight: Font.ExtraBold
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
                // body: the spec's <b>/<i>/<u>/<a> subset
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: (root.notif?.body ?? "").replace(/\n/g, "<br/>")
                    color: Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm + 1
                    wrapMode: Text.WordWrap
                    textFormat: Text.StyledText
                    linkColor: root.accent
                    onLinkActivated: link => Qt.openUrlExternally(link)
                    maximumLineCount: 4
                    elide: Text.ElideRight
                }

                // actions ("Reply", "Open", …); the default one is the card click
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    visible: acts.count > 0
                    spacing: 6
                    Repeater {
                        id: acts
                        model: (root.notif?.actions ?? []).filter(a => a.identifier !== "default")
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 28
                            radius: 9
                            color: actMa.containsMouse ? root.accent : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Text {
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, parent.width - 12)
                                text: modelData.text || "Open"
                                color: actMa.containsMouse ? Theme.Shizuku.bg : Theme.Shizuku.fg
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeSm
                                font.weight: Font.Bold
                                elide: Text.ElideRight
                            }
                            MouseArea { id: actMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.invoke() }
                        }
                    }
                }
            }
        }

        // countdown hairline
        Rectangle {
            visible: !root.critical
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 7
            x: 18
            width: (parent.width - 36) * root.remain
            height: 2
            radius: 1
            color: Theme.Shizuku.alpha(root.accent, root.hovered ? 0.9 : 0.5)
        }
    }
}
