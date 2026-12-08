// Shizuku login screen: wallpaper, stacked clock, password pill.
// Colours come from theme.conf(.user), which wallpaper.py rewrites.
import QtQuick

Rectangle {
    id: root
    width: 1920; height: 1080
    color: config.bg

    readonly property string mono: "JetBrainsMono Nerd Font"
    property int session: sessionModel.lastIndex
    property string sessionName: ""
    property bool failed: false
    property date now: new Date()

    function alpha(c, a) { const q = Qt.color(c); return Qt.rgba(q.r, q.g, q.b, a) }
    function login() { failed = false; sddm.login(user.text, password.text, session) }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Connections {
        target: sddm
        function onLoginFailed() { root.failed = true; password.text = ""; shake.restart() }
    }

    // session list; the uwsm one is preferred unless another was used last
    Repeater {
        id: sessions
        model: sessionModel
        Item {
            required property int index
            required property string name
            Component.onCompleted: {
                if (sessionModel.lastIndex <= 0 && name.toLowerCase().includes("uwsm")) root.session = index
                if (index === root.session) root.sessionName = name
            }
        }
        onItemAdded: root.refreshName()
    }
    function refreshName() { const it = sessions.itemAt(session); if (it) sessionName = it.name }
    onSessionChanged: refreshName()

    Image {
        anchors.fill: parent
        source: "background.jpg"
        fillMode: Image.PreserveAspectCrop
    }
    Rectangle { anchors.fill: parent; color: root.alpha(config.bg, 0.35) }

    Rectangle {
        id: card
        width: 400; height: 560
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round(parent.width * 0.08)
        radius: 28
        color: root.alpha(config.bg, 0.88)

        Column {
            anchors.centerIn: parent
            spacing: 18
            width: 300

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: -34
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(root.now, "hh")
                    color: config.peach
                    font.family: root.mono; font.pixelSize: 128; font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(root.now, "mm")
                    color: config.cream
                    font.family: root.mono; font.pixelSize: 128; font.bold: true
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.now, "dddd, d MMMM")
                color: config.muted
                font.family: root.mono; font.pixelSize: 15
            }

            Item { width: 1; height: 6 }

            TextInput {
                id: user
                anchors.horizontalCenter: parent.horizontalCenter
                text: userModel.lastUser
                color: config.fg
                font.family: root.mono; font.pixelSize: 18; font.bold: true
                KeyNavigation.tab: password
                onAccepted: password.forceActiveFocus()
            }

            Rectangle {
                id: pill
                width: parent.width; height: 48; radius: 24
                color: config.surface
                border.width: 2
                border.color: root.failed ? config.rose : password.activeFocus ? config.peach : "transparent"
                transform: Translate { id: nudge }
                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: nudge; property: "x"; to: -10; duration: 50 }
                    NumberAnimation { target: nudge; property: "x"; to: 10; duration: 80 }
                    NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60 }
                }
                TextInput {
                    id: password
                    anchors.fill: parent
                    anchors.leftMargin: 44; anchors.rightMargin: 44
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignHCenter
                    echoMode: eye.shown ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "●"
                    color: config.fg
                    font.family: root.mono; font.pixelSize: 16
                    clip: true
                    focus: true
                    cursorDelegate: Rectangle { width: 1; color: config.fg; visible: password.text !== "" }
                    onTextChanged: if (text) root.failed = false
                    onAccepted: root.login()
                }
                Text {
                    anchors.centerIn: parent
                    visible: password.text === ""
                    text: root.failed ? "wrong password" : "password"
                    color: root.failed ? config.rose : config.muted
                    font.family: root.mono; font.pixelSize: 14
                }
                // show password
                Text {
                    id: eye
                    property bool shown: false
                    anchors.right: parent.right; anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: shown ? "\u{F0208}" : "\u{F0209}"
                    color: shown ? config.peach : config.muted
                    font.family: root.mono; font.pixelSize: 17
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { eye.shown = !eye.shown; password.forceActiveFocus() }
                    }
                }
            }

            // click to switch session
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.sessionName
                color: config.muted
                font.family: root.mono; font.pixelSize: 13
                MouseArea {
                    anchors.fill: parent; anchors.margins: -8
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.session = (root.session + 1) % sessions.count
                }
            }
        }
    }

    // power
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 36 }
        spacing: 12
        Repeater {
            model: [
                { glyph: "\u{F04B2}", act: () => sddm.suspend() },
                { glyph: "\u{F0709}", act: () => sddm.reboot() },
                { glyph: "\u{F0425}", act: () => sddm.powerOff() }
            ]
            Rectangle {
                required property var modelData
                width: 48; height: 48; radius: 14
                color: root.alpha(config.bg, ma.containsMouse ? 0.95 : 0.8)
                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.glyph
                    color: config.fg
                    font.family: root.mono; font.pixelSize: 20
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.act() }
            }
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
