pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland

PanelWindow {
    id: panel
    required property int bottomOffset
    required property bool showNotifications
    required property bool acceptsFocus
    required property var telemetry
    readonly property var output: Pipewire.defaultAudioSink?.audio ?? null
    property int brightnessPreview: -1
    readonly property bool containsPointer: panelHover.hovered || volume.pressed || brightness.pressed || panelMedia.scrubbing
    signal refresh()
    signal close()

    anchors { bottom: true; right: true }
    margins { bottom: bottomOffset; right: 12 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "graph-controls"
    WlrLayershell.keyboardFocus: acceptsFocus ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    implicitWidth: 406
    implicitHeight: contents.implicitHeight + 30
    color: "transparent"

    HoverHandler { id: panelHover }

    function run(command: var): void {
        if (!action.running) action.exec(command);
    }

    onVisibleChanged: if (visible && showNotifications) history.running = true
    onShowNotificationsChanged: if (visible && showNotifications) history.running = true

    PwObjectTracker { objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : [] }
    Timer {
        id: brightnessCommit
        interval: 95
        onTriggered: brightnessAction.exec(["brightnessctl", "-c", "backlight", "set",
                                            panel.brightnessPreview + "%", "--min-value=1"])
    }
    Timer {
        id: brightnessReset
        interval: 900
        onTriggered: panel.brightnessPreview = -1
    }
    Process {
        id: brightnessAction
        onExited: { panel.refresh(); brightnessReset.restart(); }
    }
    Process { id: action; onExited: { panel.refresh(); if (panel.showNotifications) history.running = true; } }
    Process {
        id: history
        property var entries: []
        command: ["makoctl", "history", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { history.entries = JSON.parse(text).slice(0, 5); }
                catch (error) { history.entries = []; }
            }
        }
    }

    GlassPanel {
        anchors.fill: parent
        dense: true
        Keys.onEscapePressed: panel.close()
        ColumnLayout {
            id: contents
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 15 }
            spacing: 7
            RowLayout {
                Layout.fillWidth: true
                ConsoleHeading {
                    Layout.fillWidth: true
                    title: panel.showNotifications ? "NOTIFICATIONS" : "SESSION CONTROLS"
                    mood: panel.showNotifications ? "(•‿•)" : "(｀・ω・´)"
                }
                GraphButton { text: "×"; Accessible.name: "Close"; onClicked: panel.close() }
            }
            ColumnLayout {
                visible: !panel.showNotifications
                Layout.fillWidth: true
                spacing: 8
                ConsoleRule { Layout.fillWidth: true; section: "OUTPUT" }
                RowLayout {
                    Layout.fillWidth: true
                    GraphText { text: "󰕾  Audio"; Layout.preferredWidth: 112 }
                    GraphSlider {
                        id: volume
                        Layout.fillWidth: true
                        Accessible.name: "Output volume"
                        to: 100
                        enabled: !!panel.output
                        value: Math.round((panel.output?.volume ?? 0) * 100)
                        onMoved: if (panel.output) panel.output.volume = value / 100
                    }
                    GraphText {
                        Layout.preferredWidth: 42
                        text: panel.output ? Math.round(volume.value) + "%" : "—"
                        color: Theme.muted
                    }
                    GraphButton {
                        text: panel.output?.muted ? "󰖁" : "󰕾"
                        Accessible.name: panel.output?.muted ? "Unmute" : "Mute"
                        selected: panel.output?.muted ?? false
                        enabled: !!panel.output
                        onClicked: panel.output.muted = !panel.output.muted
                    }
                }
                RowLayout {
                    visible: !!panel.telemetry.brightness
                    Layout.fillWidth: true
                    GraphText { text: "󰃠  Display"; Layout.preferredWidth: 112 }
                    GraphSlider {
                        id: brightness
                        Layout.fillWidth: true
                        Accessible.name: "Display brightness"
                        from: 1
                        to: 100
                        value: panel.brightnessPreview >= 0 ? panel.brightnessPreview
                                                            : parseInt(panel.telemetry.brightness || "1", 10)
                        function commit(): void {
                            panel.brightnessPreview = value;
                            brightnessCommit.restart();
                        }
                        onMoved: if (!pressed) commit()
                        onPressedChanged: if (!pressed) Qt.callLater(commit)
                    }
                    GraphText {
                        Layout.preferredWidth: 42
                        text: Math.round(brightness.value) + "%"
                        color: Theme.muted
                    }
                    Item { Layout.preferredWidth: 32 }
                }
                GraphText {
                    Layout.fillWidth: true
                    text: "󰍛  Memory " + (panel.telemetry.memory ?? "—") + "%   │   Load " + (panel.telemetry.load ?? "—")
                    color: Theme.muted
                }
                ConsoleRule { Layout.fillWidth: true; section: "NOW PLAYING" }
                DockMedia { id: panelMedia; Layout.fillWidth: true; expanded: panel.visible && !panel.showNotifications }
            }
            ColumnLayout {
                Layout.fillWidth: true
                visible: panel.showNotifications
                spacing: 6
                ConsoleRule { Layout.fillWidth: true; section: "RECENT MESSAGES" }
                RowLayout {
                    Layout.fillWidth: true
                    GraphButton { text: "[ Dismiss ]"; onClicked: panel.run(["makoctl", "dismiss", "--all"]) }
                    GraphButton { text: "[ Toggle DND ]"; onClicked: panel.run(["makoctl", "mode", "-t", "do-not-disturb"]) }
                }
                GraphText { visible: !history.entries.length; text: "All quiet  (´｡• ᵕ •｡`)"; color: Theme.muted }
                Repeater {
                    model: history.entries
                    ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 2
                        GraphText {
                            Layout.fillWidth: true
                            text: modelData.summary ?? ""
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        GraphText {
                            Layout.fillWidth: true
                            text: modelData.body || modelData.app_name || ""
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            color: Theme.muted
                        }
                    }
                }
            }
        }
    }
}
