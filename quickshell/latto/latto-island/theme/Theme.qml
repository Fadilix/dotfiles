pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

// Visual constants: font, palette, geometry and motion.
QtObject {
    // The `fontFamily` config key if set, otherwise the system's default Qt
    // font (chosen by qt6ct, KDE or the platform theme).
    readonly property string fontFamily: Settings.fontFamily !== "" ? Settings.fontFamily : Qt.application.font.family

    readonly property int fontCaption: 10
    readonly property int fontSmall: 11
    readonly property int fontBody: 13
    readonly property int fontTitle: 16
    readonly property int fontDisplay: 34

    // Palette: from the desktop theme (~/.config/themes/current.json, set with the
    // "theme" command), with the original latto colors as fallbacks.
    property var desktop: ({})
    readonly property var dt: desktop.latto || ({})
    readonly property color island: dt.island || "#000000"
    readonly property color bar: dt.bar || "#08080a"
    readonly property color surface: dt.surface || "#141416"
    readonly property color surfaceRaised: dt.surfaceRaised || "#26262a"
    readonly property color button: dt.button || "#19191d"
    readonly property color popover: dt.popover || "#101013"
    readonly property color chip: dt.chip || "#111114"
    readonly property color border: Qt.rgba(1, 1, 1, 0.08)
    readonly property color text: dt.text || "#f5f5f7"
    readonly property color textSecondary: dt.textSecondary || "#a1a1a6"
    readonly property color textTertiary: dt.textTertiary || "#636366"
    readonly property color accent: dt.accent || Settings.accentColor
    readonly property color red: dt.red || "#ff453a"
    readonly property color orange: "#ff9f0a"
    readonly property color yellow: dt.yellow || "#ffd60a"
    readonly property color green: dt.green || "#30d158"

    property FileView desktopFile: FileView {
        path: Quickshell.env("HOME") + "/.config/themes/current.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { desktop = JSON.parse(text()) } catch (e) {} }
    }
    property IpcHandler themeIpc: IpcHandler {
        target: "theme"
        function reload(): void { desktopFile.reload() }
    }
    readonly property color cyan: "#64d2ff"
    readonly property color blue: "#0a84ff"
    readonly property color indigo: "#5e5ce6"
    // Agent identity colors; user overrides also support future adapters.
    readonly property color claude: agentColor("claude")
    function agentColor(agent) {
        const name = (agent || "").toLowerCase().trim();
        const key = name === "claude code" ? "claude" : name;
        const overrides = Settings.agentColors || {};
        if (overrides[key]) return overrides[key];
        if (key === "claude") return "#d97757";
        if (key === "kiro") return "#9046ff";
        if (key === "codex") return "#7a9dff";
        return accent;
    }

    // Island geometry
    readonly property int topMargin: 8
    readonly property int compactHeight: 36
    readonly property int idleWidth: 210
    readonly property int activityWidth: 340
    readonly property int expandedWidth: 600
    readonly property int expandedHeight: 276
    readonly property int expandedRadius: 34
    readonly property int notificationWidth: 420
    readonly property int notificationHeight: 76
    readonly property int notificationRadius: 28
    // What the island shrinks to before disappearing in fullscreen.
    readonly property int dotSize: 12
    readonly property int padding: 18
    readonly property int cardRadius: 18

    // Motion. Curves are cubic beziers in the [x1, y1, x2, y2, 1, 1] form that
    // Easing.BezierSpline expects.
    readonly property var springCurve: [0.34, 1.36, 0.64, 1, 1, 1]    // overshoots, then settles
    readonly property var settleCurve: [0.3, 1.12, 0.5, 1, 1, 1]      // gentler overshoot
    readonly property var smoothCurve: [0.32, 0.72, 0, 1, 1, 1]       // quick start, soft landing
    readonly property var exitCurve: [0.4, 0, 1, 1, 1, 1]             // accelerates away

    readonly property int expandDuration: 560
    readonly property int collapseDuration: 460
    readonly property int morphDuration: 480
    readonly property int fadeDuration: 200

    // Blur transitions: hidden content sits blurred and sharpens as it
    // appears. Swaps between views (blur-replace) use a lighter blur.
    readonly property real hiddenBlur: 1.0
    readonly property real swapBlur: 0.55
    readonly property int swapDuration: 340

    // Hover debounce: brushing past does not open, leaving always closes.
    readonly property int hoverOpenDelay: 70
    readonly property int hoverCloseDelay: 240
}
