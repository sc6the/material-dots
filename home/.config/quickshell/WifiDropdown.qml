pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: popup

    required property int bottomOffset
    required property int leftOffset
    required property font textFont
    property var networks: []
    property string message: ""
    property var passwordNetwork: null
    readonly property bool containsPointer: menuHover.hovered
    readonly property bool editingPassword: passwordNetwork !== null && surface.Window.active
    signal networkChanged()
    signal closeRequested()

    visible: false
    anchors { bottom: true; left: true }
    margins { bottom: popup.bottomOffset; left: popup.leftOffset }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "graph-wifi-menu"
    WlrLayershell.keyboardFocus: passwordNetwork ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    implicitWidth: 304
    implicitHeight: content.implicitHeight + 27
    color: "transparent"

    function scan(rescan: bool): void {
        if (scanner.running || task.running)
            return;
        message = "";
        scanner.exec(["nmcli", "-t", "--escape", "yes", "-f",
                      "IN-USE,SSID,SIGNAL,SECURITY,DEVICE", "device", "wifi", "list",
                      "--rescan", rescan ? "yes" : "no"]);
    }

    function connectNetwork(network: var, ask: bool): void {
        task.network = network;
        task.ask = ask;
        task.pendingPassword = ask ? password.text : "";
        task.stdinEnabled = ask;
        message = "Connecting…";
        const command = ["nmcli", "--wait", "25"];
        if (ask)
            command.push("--ask");
        task.exec(command.concat(["device", "wifi", "connect", network.name,
                                  "ifname", network.device]));
    }

    onVisibleChanged: {
        if (visible) {
            surface.forceActiveFocus();
            scan(false);
        } else {
            passwordNetwork = null;
            password.clear();
        }
    }

    Process {
        id: scanner
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { id: scanOutput }
        stderr: StdioCollector { id: scanError }

        onExited: exitCode => {
            if (exitCode !== 0) {
                popup.message = scanError.text.trim() || "Unable to scan for Wi-Fi";
                return;
            }

            // In terse mode nmcli escapes colons and backslashes in field values.
            const entries = new Map();
            for (const line of scanOutput.text.split("\n")) {
                const values = line.replace(/\\([:\\])|:/g, (match, escaped) =>
                    escaped === undefined ? "\u0000" : escaped).split("\u0000");
                const [inUse, name, signal, security, device] = values;
                if (!name || !device)
                    continue;
                const network = { name, device, signal: Number(signal), security, active: inUse === "*" };
                const key = name + "\u0000" + security;
                const previous = entries.get(key);
                if (!previous || network.active || (!previous.active && network.signal > previous.signal))
                    entries.set(key, network);
            }
            popup.networks = [...entries.values()].sort((a, b) => Number(b.active) - Number(a.active) || b.signal - a.signal);
        }
    }

    Process {
        id: task
        property var network: null
        property bool ask: false
        property string pendingPassword: ""
        environment: ({ LC_ALL: "C" })
        stderr: StdioCollector { id: taskError }

        onStarted: {
            if (ask) {
                write(pendingPassword + "\n");
                pendingPassword = "";
                stdinEnabled = false;
                password.clear();
            }
        }

        onExited: exitCode => {
            pendingPassword = "";
            if (exitCode === 0) {
                popup.passwordNetwork = null;
                popup.message = "";
                popup.networkChanged();
                if (popup.visible)
                    Qt.callLater(() => popup.scan(false));
            } else if (!popup.visible) {
                return;
            } else if (network && !ask && network.security && network.security !== "--"
                       && !network.security.includes("802.1X")) {
                popup.message = "";
                popup.passwordNetwork = network;
                password.forceActiveFocus();
            } else {
                popup.message = taskError.text.trim() || "Could not change the Wi-Fi connection";
                if (popup.passwordNetwork)
                    password.forceActiveFocus();
            }
        }
    }

    component MenuButton: Button {
        id: button
        font: popup.textFont
        implicitHeight: 28
        horizontalPadding: 8

        background: Rectangle {
            radius: Theme.cornerRadius
            color: button.down ? Theme.wash : button.hovered || button.activeFocus ? Theme.wash : Theme.paper
        }

        contentItem: Text {
            text: button.text
            font: button.font
            color: button.enabled ? Theme.ink : Theme.muted
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    GlassPanel {
        id: surface
        anchors.fill: parent
        dense: true
        radius: Theme.panelRadius
        Keys.onEscapePressed: popup.closeRequested()

        HoverHandler { id: menuHover; blocking: false }

        ColumnLayout {
            id: content
            x: 15
            y: 12
            width: parent.width - 30
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                ConsoleHeading {
                    Layout.fillWidth: true
                    title: "WI-FI"
                    mood: popup.networks.some(network => network.active) ? "( •̀ᴗ•́ )" : "(・_・)"
                }
                MenuButton {
                    text: scanner.running ? "Scanning…" : "[ Scan ]"
                    enabled: !scanner.running && !task.running
                    onClicked: popup.scan(true)
                }
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: popup.message || (!popup.networks.length && !scanner.running ? "No networks found  (｡•́︿•̀｡)" : "")
                wrapMode: Text.Wrap
                color: Theme.muted
                font: popup.textFont
            }

            RowLayout {
                visible: popup.passwordNetwork !== null
                Layout.fillWidth: true

                TextField {
                    id: password
                    Layout.fillWidth: true
                    placeholderText: "Wi-Fi password"
                    color: Theme.ink
                    placeholderTextColor: Theme.muted
                    font: popup.textFont
                    echoMode: TextInput.Password
                    enabled: !task.running
                    background: Rectangle {
                        color: password.activeFocus ? Theme.wash : Theme.paper
                        border.color: password.activeFocus ? Theme.muted : Theme.line
                        radius: Theme.cornerRadius
                    }
                    onAccepted: {
                        if (text.length && popup.passwordNetwork)
                            popup.connectNetwork(popup.passwordNetwork, true);
                    }
                }
                MenuButton {
                    text: "Join"
                    enabled: password.length > 0 && !task.running
                    onClicked: popup.connectNetwork(popup.passwordNetwork, true)
                }
            }

            ConsoleRule { Layout.fillWidth: true; section: "NETWORKS" }

            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 238)
                clip: true
                spacing: 3
                model: popup.networks
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                delegate: MenuButton {
                    id: entry
                    required property var modelData
                    width: ListView.view.width - 8
                    implicitHeight: 31
                    enabled: !task.running && !scanner.running
                    Accessible.name: modelData.name + (modelData.active ? ", connected. Click to disconnect." : "")
                    onClicked: {
                        popup.passwordNetwork = null;
                        password.clear();
                        if (modelData.active) {
                            task.network = null;
                            task.ask = false;
                            popup.message = "Disconnecting…";
                            task.exec(["nmcli", "--wait", "15", "device", "disconnect", modelData.device]);
                        } else {
                            popup.connectNetwork(modelData, false);
                        }
                    }

                    contentItem: RowLayout {
                        spacing: 8
                        Text {
                            Layout.fillWidth: true
                            color: Theme.ink
                            font: popup.textFont
                            text: entry.modelData.name
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: entry.modelData.active
                            text: "Connected"
                            color: Theme.muted
                            font.pointSize: popup.textFont.pointSize * 0.75
                            font.family: popup.textFont.family
                        }
                        Row {
                            spacing: 2
                            Repeater {
                                model: 4
                                Rectangle {
                                    required property int index
                                    width: 3
                                    height: 7 + index * 2
                                    y: 13 - height
                                    radius: 1
                                    color: entry.modelData.signal > index * 25 ? Theme.ink : Theme.line
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
