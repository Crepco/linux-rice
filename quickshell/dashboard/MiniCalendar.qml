import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Compact month calendar with ‹ › navigation; today is a filled rounded square.
ColumnLayout {
    id: root
    spacing: 6

    property int year: new Date().getFullYear()
    property int month: new Date().getMonth()
    readonly property var today: new Date()
    readonly property int offset: new Date(year, month, 1).getDay()
    readonly property int days: new Date(year, month + 1, 0).getDate()
    readonly property int prevDays: new Date(year, month, 0).getDate()

    function step(d) {
        let m = month + d, y = year
        if (m < 0) { m = 11; y-- } else if (m > 11) { m = 0; y++ }
        month = m; year = y
    }

    RowLayout {
        Layout.fillWidth: true
        Nav { glyph: "󰅁"; onTapped: root.step(-1) }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDate(new Date(root.year, root.month, 1), "MMMM yyyy")
            color: Theme.Shizuku.cream
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeMd
            font.weight: Font.DemiBold
            MouseArea { anchors.fill: parent; onClicked: { root.year = root.today.getFullYear(); root.month = root.today.getMonth() } }
        }
        Nav { glyph: "󰅂"; onTapped: root.step(1) }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 7
        rowSpacing: 2
        columnSpacing: 2
        Repeater {
            model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
            Text {
                required property string modelData
                required property int index
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: index === 0 || index === 6 ? Theme.Shizuku.peach : Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 1
                font.weight: Font.DemiBold
            }
        }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property int day: index - root.offset + 1
                readonly property bool inMonth: day >= 1 && day <= root.days
                readonly property int shown: inMonth ? day : day < 1 ? root.prevDays + day : day - root.days
                readonly property bool isToday: inMonth && day === root.today.getDate()
                    && root.month === root.today.getMonth() && root.year === root.today.getFullYear()
                readonly property bool weekend: index % 7 === 0 || index % 7 === 6
                Layout.fillWidth: true
                implicitHeight: 26
                Rectangle {
                    anchors.centerIn: parent
                    width: 26; height: 26; radius: 7
                    color: parent.isToday ? Theme.Shizuku.peach : "transparent"
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.shown
                    color: parent.isToday ? Theme.Shizuku.bg
                         : !parent.inMonth ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.22)
                         : parent.weekend ? Theme.Shizuku.peachHi : Theme.Shizuku.fg
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm
                    font.weight: parent.isToday ? Font.Bold : Font.Normal
                }
            }
        }
    }

    component Nav: Rectangle {
        property string glyph: ""
        signal tapped()
        implicitWidth: 24; implicitHeight: 24; radius: 7
        color: nma.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.18) : "transparent"
        Text { anchors.centerIn: parent; text: parent.glyph; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 16 }
        MouseArea { id: nma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
    }
}
