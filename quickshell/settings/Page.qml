import QtQuick
import QtQuick.Layouts

// Scrolling column with a heading, for pages made of cards.
Flickable {
    id: root
    property string title: ""
    property string subtitle: ""
    default property alias items: column.data
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: column
        width: root.width
        spacing: 10
        PageTitle { Layout.fillWidth: true; Layout.bottomMargin: 4; title: root.title; subtitle: root.subtitle }
    }
}
