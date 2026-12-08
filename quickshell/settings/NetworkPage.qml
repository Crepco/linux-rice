import QtQuick
import QtQuick.Layouts
import "../" as Theme
import "../controls"

// The control-center Wi-Fi and Bluetooth pages, side by side as tabs.
ColumnLayout {
    id: root
    spacing: 12
    property string tab: "wifi"

    PageTitle { Layout.fillWidth: true; title: "Network"; subtitle: "Wi-Fi and Bluetooth." }
    RowLayout {
        spacing: 8
        Chip { text: "\u{F05A9}  Wi-Fi"; current: root.tab === "wifi"; onTapped: root.tab = "wifi" }
        Chip { text: "\u{F00AF}  Bluetooth"; current: root.tab === "bluetooth"; onTapped: root.tab = "bluetooth" }
    }
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: pager.item ? pager.item.implicitHeight : 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Loader {
            id: pager
            width: Math.min(parent.width, 520)
            sourceComponent: root.tab === "wifi" ? wifi : bt
        }
    }
    Component { id: wifi; WifiPage { showBack: false } }
    Component { id: bt; BluetoothPage { showBack: false } }
}
