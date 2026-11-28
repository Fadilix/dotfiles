pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Colors of the current desktop theme, read from ~/.config/themes/current.json
// (written by the "theme" command). Recolors live when the file changes.
Singleton {
    id: theme

    property var data: ({})
    readonly property var qs: data.quickshell || ({})

    readonly property string name: data.name || "glass"
    readonly property color background: qs.background || "#452b2b"
    readonly property color foreground: qs.foreground || "#dfeaeb"
    readonly property color color1: qs.color1 || "#3CBDD2"
    readonly property color color2: qs.color2 || "#57B3D1"
    readonly property color color4: qs.color4 || "#68D1DF"
    readonly property color accent: qs.color5 || "#B7ABB1"
    readonly property color muted: qs.color8 || "#9ca3a4"
    readonly property color accent2: qs.color13 || "#B7ABB1"
    readonly property color card: qs.card || "#09090d"
    readonly property color onAccent: data.onAccent || "#0b0b0f"
    readonly property color red: data.red || "#e0787f"

    function cardTint(a) { return Qt.rgba(card.r, card.g, card.b, a) }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/themes/current.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { theme.data = JSON.parse(text()) } catch (e) { console.warn("theme: bad current.json", e) }
        }
    }

    IpcHandler {
        target: "theme"
        function reload(): void { file.reload() }
        function current(): string { return theme.name }
    }
}
