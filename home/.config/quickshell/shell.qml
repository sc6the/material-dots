//@ pragma UseQApplication
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: shell
    property var workspaces: []
    property var windows: ({})
    property var focusedWindow: null
    property string focusedOutput: ""
    property var telemetry: ({})
    property string menu: ""
    property var primaryWallpaper: null
    readonly property var mainScreen: Quickshell.screens[0] ?? null

    function toggle(name: string): void { menu = menu === name ? "" : name; }

    IpcHandler {
        target: "graph"
        function wallpapers(): void { shell.toggle("gallery"); }
        function controls(): void { shell.toggle("controls"); }
        function dock(): void { barLoader.item?.toggleDock(); }
        function refresh(): void { Theme.refresh(); }
        function close(): void { shell.menu = ""; }
        function state(): string {
            return JSON.stringify({menu: shell.menu, wallpaper: Theme.palette.source,
                                   accent: String(Theme.accent), active: shell.focusedWindow,
                                   motion: shell.primaryWallpaper?.motionStatus ?? "",
                                   motionPosition: shell.primaryWallpaper?.motionPosition ?? 0});
        }
    }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Process {
        id: events
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        onExited: reconnect.restart()
        stdout: SplitParser {
            onRead: line => {
                let event;
                try { event = JSON.parse(line); } catch (error) { return; }
                if (event.WorkspacesChanged) {
                    shell.workspaces = event.WorkspacesChanged.workspaces;
                    shell.focusedOutput = shell.workspaces.find(ws => ws.is_focused)?.output ?? "";
                } else if (event.WorkspaceActivated) {
                    const activated = event.WorkspaceActivated;
                    const target = shell.workspaces.find(ws => ws.id === activated.id);
                    if (target) {
                        if (activated.focused)
                            shell.focusedOutput = target.output ?? "";
                        shell.workspaces = shell.workspaces.map(ws => ws.output === target.output
                            ? Object.assign({}, ws, {is_active: ws.id === target.id}) : ws);
                    }
                } else if (event.WindowsChanged) {
                    shell.windows = event.WindowsChanged.windows.reduce((records, w) => { records[w.id] = w; return records; }, {});
                    shell.focusedWindow = (event.WindowsChanged.windows.find(w => w.is_focused) ?? {}).id ?? null;
                } else if (event.WindowOpenedOrChanged) {
                    const w = event.WindowOpenedOrChanged.window;
                    shell.windows = Object.assign({}, shell.windows, {[w.id]: w});
                    if (w.is_focused)
                        shell.focusedWindow = w.id;
                } else if (event.WindowFocusChanged) {
                    shell.focusedWindow = event.WindowFocusChanged.id;
                    if (shell.focusedWindow !== null && ["wifi", "battery", "tray"].includes(shell.menu))
                        shell.menu = "";
                } else if (event.WindowClosed) {
                    const records = Object.assign({}, shell.windows);
                    delete records[event.WindowClosed.id];
                    shell.windows = records;
                }
            }
        }
    }
    Timer { id: reconnect; interval: 1800; onTriggered: events.running = true }

    Process {
        id: status
        command: [Theme.cli, "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { shell.telemetry = JSON.parse(text); }
                catch (error) { console.warn("Graph status:", error); }
            }
        }
    }
    Timer { interval: 4500; repeat: true; running: true; onTriggered: status.running = true }

    Variants {
        model: Quickshell.screens
        delegate: WallpaperSurface {
            id: wallpaperSurface
            function syncPrimary(): void {
                if (screen === shell.mainScreen)
                    shell.primaryWallpaper = wallpaperSurface;
            }
            Component.onCompleted: syncPrimary()
            Connections {
                target: shell
                function onMainScreenChanged() { wallpaperSurface.syncPrimary(); }
            }
        }
    }

    Loader {
        id: barLoader
        active: shell.mainScreen !== null
        sourceComponent: GraphBar {
            screen: shell.mainScreen
            focusedOutput: shell.focusedOutput
            workspaces: shell.workspaces
            windowTitle: shell.windows[shell.focusedWindow]?.title ?? ""
            now: clock.date
            telemetry: shell.telemetry
            menu: shell.menu
            onToggle: name => shell.toggle(name)
            onClose: shell.menu = ""
            onStatusRefresh: status.running = true
        }
    }

    WallpaperGallery {
        screen: shell.mainScreen
        motionStatus: shell.primaryWallpaper?.motionStatus ?? ""
        motionError: shell.primaryWallpaper?.motionError ?? ""
        visible: shell.menu === "gallery" && shell.mainScreen !== null
        onClose: shell.menu = ""
    }
}
