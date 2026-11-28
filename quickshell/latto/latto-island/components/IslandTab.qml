import QtQuick
import "../theme"

// One labelled tab of the expanded view. The selected tab is in full contrast
// with an accent underline drawn by ExpandedView.
Item {
    id: root

    signal activated()

    property string icon: ""
    property string text: ""
    property bool selected: false

    implicitWidth: label.implicitWidth + 20
    implicitHeight: 26

    Accessible.role: Accessible.PageTab
    Accessible.name: text

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.selected ? Theme.text : mouse.containsMouse ? Theme.textSecondary : Theme.textTertiary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSmall
        font.weight: root.selected ? Font.DemiBold : Font.Medium
        Behavior on color { ColorAnimation { duration: Theme.fadeDuration } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
