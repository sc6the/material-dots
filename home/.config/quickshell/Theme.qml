pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: theme
    readonly property string home: Quickshell.env("HOME")
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config"
    readonly property string cli: home + "/.local/bin/graph-theme"
    readonly property int cornerRadius: 6
    readonly property int panelRadius: 8
    readonly property string family: "DotMatrix Mono Icons"
    property var palette: ({})
    property bool motionPaused: false
    readonly property color paper: palette.paper || "#141c24"
    readonly property color surface: palette.surface || paper
    readonly property color wash: palette.wash || surface
    readonly property color line: palette.line || "#57717a"
    readonly property color ink: palette.ink || "#e4edf0"
    readonly property color muted: palette.muted || ink
    readonly property color accent: palette.accent || ink
    readonly property color second: palette.second || accent
    readonly property color danger: palette.danger || ink
    readonly property color glass: Qt.alpha(paper, .86)
    readonly property color sheet: Qt.alpha(paper, .93)

    function refresh(): void { data.reload(); }

    property FileView changeSignal: FileView {
        path: theme.config + "/graph-rice/changed"
        watchChanges: true
        onFileChanged: { reload(); theme.refresh(); }
    }

    property FileView sourceFile: FileView {
        id: data
        path: theme.config + "/graph-rice/current/state.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { theme.palette = JSON.parse(text()); }
            catch (error) { console.warn("Graph palette:", error); }
        }
    }
}
