import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

// Theme picker. Toggle with Super+Shift+T or: qs ipc call themes toggle
// Enter applies and closes, Shift+Enter applies and stays open.
GlassPanel {
    id: panel

    property var themes: []
    property bool applying: false
    readonly property string cli: Quickshell.env("HOME") + "/.config/themes/theme"

    cardWidth: 560
    cardHeight: 92 + Math.max(themes.length, 1) * 58
    focusItem: list

    onOpened: dumpProc.running = true

    function apply(index, stay) {
        var t = themes[index]
        if (!t) return
        selected = index
        applying = true
        setProc.command = [cli, "set", t.name]
        setProc.running = true
        if (!stay) close()
    }

    Process {
        id: dumpProc
        command: [panel.cli, "dump"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    panel.themes = JSON.parse(this.text)
                    var i = panel.themes.findIndex(t => t.name === Theme.name)
                    panel.selected = Math.max(i, 0)
                    list.positionViewAtIndex(panel.selected, ListView.Contain)
                } catch (e) {}
            }
        }
    }
    Process { id: setProc; onExited: panel.applying = false }

    IpcHandler {
        target: "themes"
        function toggle() { panel.toggle() }
    }
    GlobalShortcut {
        name: "themes"
        description: "Open the theme picker"
        onPressed: panel.toggle()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            GlassLabel { text: "Theme"; color: panel.walForeground; font.pixelSize: 15; font.bold: true }
            Item { Layout.fillWidth: true }
            GlassLabel {
                text: panel.applying ? "Applying..." : "enter apply   shift+enter keep open   esc close"
                color: panel.walMuted
                font.pixelSize: 11
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: panel.themes
            currentIndex: panel.selected
            boundsBehavior: Flickable.StopAtBounds

            Keys.onPressed: event => {
                var n = panel.themes.length
                if (n === 0) return
                var ctrl = event.modifiers & Qt.ControlModifier
                event.accepted = true
                if (event.key === Qt.Key_Escape) panel.close()
                else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N)) || (!ctrl && event.key === Qt.Key_J))
                    panel.selected = (panel.selected + 1) % n
                else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P)) || (!ctrl && event.key === Qt.Key_K))
                    panel.selected = (panel.selected + n - 1) % n
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    panel.apply(panel.selected, event.modifiers & Qt.ShiftModifier)
                else event.accepted = false
            }

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool active: index === panel.selected
                readonly property bool current: modelData.name === Theme.name
                width: list.width
                height: 52
                radius: 12
                color: active ? panel.tint(panel.walAccent, 0.16) : "transparent"
                border.width: active ? 1 : 0
                border.color: panel.tint(panel.walAccent, 0.5)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 14
                    spacing: 12

                    ColumnLayout {
                        spacing: 1
                        GlassLabel { text: row.modelData.label; color: panel.walForeground; font.pixelSize: 13; font.bold: row.active }
                        GlassLabel {
                            text: row.current ? "Current" : (row.modelData.name === "wallpaper" ? "Follows the wallpaper" : "")
                            visible: text !== ""
                            color: panel.walMuted
                            font.pixelSize: 10
                        }
                    }
                    Item { Layout.fillWidth: true }

                    // The theme's own colors: background steps, text, accents, then the folder color.
                    Rectangle {
                        Layout.preferredWidth: strip.implicitWidth + 12
                        Layout.preferredHeight: 30
                        radius: 8
                        color: row.modelData.base
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.08)
                        Row {
                            id: strip
                            anchors.centerIn: parent
                            spacing: 4
                            Repeater {
                                model: [row.modelData.surface0, row.modelData.surface2, row.modelData.subtext0, row.modelData.text,
                                        row.modelData.accent, row.modelData.accent2, row.modelData.red, row.modelData.green,
                                        row.modelData.yellow, row.modelData.folder[0]]
                                Rectangle {
                                    required property var modelData
                                    width: 16; height: 16; radius: 4
                                    color: modelData
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: mouse => panel.hover(this, mouse, row.index)
                    onClicked: panel.apply(row.index, true)
                }
            }
        }
    }
}
