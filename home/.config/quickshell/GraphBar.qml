pragma ComponentBehavior: Bound
import QtCore
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: bar
    required property string focusedOutput
    required property var workspaces
    required property string windowTitle
    required property date now
    required property var telemetry
    required property string menu
    signal toggle(string name)
    signal close()
    signal statusRefresh()
    readonly property var outputAudio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var battery: UPower.displayDevice
    readonly property font menuFont: Qt.font({family: Theme.family, pixelSize: 16})
    readonly property int sideInset: 10
    readonly property int topInset: 6
    readonly property int popupOffset: height + 5
    readonly property bool dropdownOpen: menu !== "" && menu !== "gallery"
    property string selectedMascot: "cat"

    Settings {
        id: dockPreferences
        location: Qt.resolvedUrl(Theme.config + "/graph-rice/mascot.ini")
        category: "Dock"
    }

    Settings {
        id: previousDockPreferences
        location: Qt.resolvedUrl(Quickshell.stateDir + "/dock.ini")
        category: "Dock"
    }

    Component.onCompleted: {
        const saved = dockPreferences.value("mascot", "");
        selectMascot(saved || previousDockPreferences.value("mascot", "cat"));
    }

    function selectMascot(name: string): void {
        const key = dockTrigger.mascotOptions.some(option => option.key === name) ? name : "cat";
        selectedMascot = key;
        if (dockPreferences.value("mascot", "") === key)
            return;
        dockPreferences.setValue("mascot", key);
        dockPreferences.sync();
    }

    function toggleDock(): void {
        if (dock.pinned) {
            dock.pinned = false;
            dock.open = false;
        } else {
            if (bar.menu) bar.close();
            dock.pinned = true;
            dock.open = true;
            shortcutRepeater.itemAt(0)?.forceActiveFocus();
        }
    }

    anchors { top: true; left: true; right: true }
    margins { left: bar.sideInset; right: bar.sideInset; top: bar.topInset }
    implicitHeight: 40
    WlrLayershell.namespace: "graph-bar"
    color: "transparent"

    GlassPanel {
        terminalFrame: false
        anchors.fill: parent
        radius: 8
    }

    MouseArea {
        anchors.fill: parent
        enabled: bar.dropdownOpen
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: bar.close()
    }

    RowLayout {
        anchors { left: parent.left; right: dockTrigger.left; top: parent.top; bottom: parent.bottom
                  leftMargin: 8; rightMargin: 14 }
        spacing: 5
        Repeater {
            model: bar.workspaces.filter(w => w.output === (bar.focusedOutput || bar.screen?.name))
                          .sort((a, b) => a.idx - b.idx)
            GraphButton {
                id: workspace
                required property var modelData
                text: modelData.name || String(modelData.idx).padStart(2, "0")
                selected: modelData.is_active
                horizontalPadding: 8
                Accessible.name: "Workspace " + text

                contentItem: Item {
                    implicitWidth: Math.max(19, indexLabel.implicitWidth)
                    implicitHeight: indexLabel.implicitHeight + 5

                    GraphText {
                        id: indexLabel
                        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
                        text: workspace.text
                        font.bold: workspace.selected
                        color: workspace.selected ? Theme.ink : Theme.muted
                    }

                    Row {
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        spacing: 2
                        opacity: workspace.selected ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        Rectangle { width: 10; height: 2; color: Theme.accent }
                        Rectangle { width: 2; height: 2; color: Theme.accent }
                    }
                }

                background: Rectangle {
                    radius: Theme.cornerRadius
                    color: workspace.hovered || workspace.visualFocus
                           ? Qt.alpha(Theme.wash, .65) : "transparent"
                }

                onClicked: Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(modelData.idx)])
            }
        }
        GraphText { text: "│"; color: Theme.line }
        GraphText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            color: Theme.muted
            text: bar.windowTitle
        }
    }

    MediaIsland {
        id: dockTrigger
        anchors.centerIn: parent
        player: dockPlayer.playingPlayer
        outputId: Pipewire.defaultAudioSink?.id ?? 0
        maximumWidth: Math.max(98, Math.min(366, 2 * (modules.x - bar.width / 2 - 12)))
        charging: bar.battery?.state === UPowerDeviceState.Charging
        lowBattery: bar.battery?.state === UPowerDeviceState.Discharging && bar.battery.percentage <= .20
        mascotId: bar.selectedMascot
        selected: dock.pinned
        onClicked: bar.toggleDock()
        HoverHandler {
            id: dockTriggerHover
            onHoveredChanged: if (hovered && !bar.menu) dock.open = true
        }
    }

    Row {
        id: modules
        anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
        spacing: 3
        GraphButton {
            visible: bar.width >= 970
            text: "󰍛 " + (bar.telemetry.memory !== undefined ? bar.telemetry.memory + "%" : "—")
            Accessible.name: "System monitor"
            onClicked: Quickshell.execDetached(["foot", Theme.home + "/.local/bin/graph-btop"])
        }
        GraphButton {
            text: bar.outputAudio?.muted ? "󰖁" : (bar.outputAudio ? "󰕾 " + Math.round(bar.outputAudio.volume * 100) + "%" : "󰕾")
            Accessible.name: "Audio and brightness"
            selected: bar.menu === "controls"
            onClicked: bar.toggle("controls")
        }
        GraphButton {
            id: batteryButton
            visible: bar.battery?.isPresent ?? false
            text: "󰁹 " + Math.round((bar.battery?.percentage ?? 0) * 100) + "%"
            selected: bar.menu === "battery"
            Accessible.name: "Battery and power profiles"
            onClicked: bar.toggle("battery")
        }
        GraphButton {
            id: trayButton
            visible: trayItems.count > 0
            text: "󰍜 " + trayItems.count
            selected: bar.menu === "tray"
            Accessible.name: "System tray"
            onClicked: bar.toggle("tray")
        }
        GraphButton {
            id: networkButton
            text: bar.telemetry.wired ? "󰈀" : bar.telemetry.wifi ? "󰖩" : "󰖪"
            selected: bar.menu === "wifi"
            Accessible.name: "Network"
            onClicked: bar.toggle("wifi")
        }
        GraphButton {
            text: "󰂚" + (bar.telemetry.notifications ? " " + bar.telemetry.notifications : "")
            Accessible.name: "Notifications"
            onClicked: bar.toggle("notifications")
        }
        GraphButton {
            text: "󰐥"
            Accessible.name: "Session options"
            onClicked: { bar.close(); Quickshell.execDetached([Theme.home + "/.local/bin/graph-logout"]); }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: dismissLayer
            required property var modelData
            screen: modelData
            visible: bar.dropdownOpen
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "graph-menu-dismiss"
            color: "transparent"
            // Leave the bar's buttons clickable while a dropdown is open.
            mask: Region {
                intersection: Intersection.Xor
                x: bar.sideInset
                y: bar.topInset
                width: dismissLayer.screen === bar.screen ? bar.width : 0
                height: bar.height
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: bar.close()
            }
        }
    }

    PanelWindow {
        id: dock
        property bool pinned: false
        property bool open: false
        property bool mascotPickerOpen: false
        readonly property bool requested: open && bar.menu === ""
        property real reveal: requested ? 1 : 0
        visible: requested || reveal > 0
        screen: bar.screen
        anchors.top: true
        margins.top: bar.height + 5
        implicitWidth: Math.min(Math.max(714, Math.ceil(shortcutRow.implicitWidth) + 32), (screen?.width ?? 740) - 24)
        implicitHeight: dockContents.implicitHeight + 32
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "graph-dock"
        WlrLayershell.keyboardFocus: pinned && requested ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        mask: Region {
            width: dock.requested ? dock.width : 0
            height: dock.height
        }
        Behavior on reveal { NumberAnimation { duration: 220; easing.type: Easing.InOutCubic } }
        onVisibleChanged: if (!visible) mascotPickerOpen = false

        HoverHandler { id: dockHover }
        Timer {
            interval: 270
            running: dock.open && !dock.pinned && !dockTriggerHover.hovered && !dockHover.hovered && !dockPlayer.choosingAudio
            onTriggered: dock.open = false
        }

        GlassPanel {
            anchors.fill: parent
            Keys.onEscapePressed: {
                if (dock.mascotPickerOpen) {
                    dock.mascotPickerOpen = false;
                    mascotButton.forceActiveFocus();
                } else if (dock.pinned) {
                    bar.toggleDock();
                }
            }
            opacity: dock.reveal
            transform: Translate { y: -7 * (1 - dock.reveal) }
            ColumnLayout {
                id: dockContents
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                spacing: 9
                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.max(dockTitle.implicitHeight + 2, mascotButton.implicitHeight)

                    GraphText {
                        id: dockTitle
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        text: dock.width < 430 ? "┌─ DOCK" : "┌─ COMMAND DOCK"
                        color: Theme.accent
                        font.bold: true
                    }
                    GraphText {
                        id: dockClock
                        anchors.centerIn: parent
                        text: Qt.formatDateTime(bar.now, dock.width < 540 ? "HH:mm" : "HH:mm  ·  ddd dd MMM")
                        color: Theme.ink
                        font.bold: true
                    }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 5

                        GraphText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: dock.pinned && dock.width >= 540
                            text: "󰐃"
                            color: Theme.muted
                            Accessible.name: "Dock pinned"
                        }
                        GraphButton {
                            id: mascotButton
                            text: dock.width < 480 ? "Mascot" : "󰄛  Mascot"
                            padding: 5
                            horizontalPadding: 8
                            selected: dock.mascotPickerOpen
                            Accessible.name: "Choose dock mascot"
                            onClicked: dock.mascotPickerOpen = !dock.mascotPickerOpen
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    visible: dock.mascotPickerOpen
                    enabled: dock.mascotPickerOpen
                    columns: dock.width < 550 ? 2 : 4
                    uniformCellWidths: true
                    columnSpacing: 7
                    rowSpacing: 5
                    // Resize the dock surface once per toggle. Fade only the picker.
                    opacity: dock.mascotPickerOpen ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutQuad } }

                    Repeater {
                        model: dockTrigger.mascotOptions
                        GraphButton {
                            id: choice
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 62
                            text: modelData.name
                            selected: bar.selectedMascot === modelData.key
                            Accessible.checkable: true
                            Accessible.checked: choice.selected
                            onClicked: {
                                bar.selectMascot(modelData.key);
                                dock.mascotPickerOpen = false;
                                if (dock.pinned) mascotButton.forceActiveFocus();
                            }
                            contentItem: ColumnLayout {
                                spacing: 2
                                GraphText {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.preferredHeight: 28
                                    horizontalAlignment: Text.AlignHCenter
                                    lineHeight: 0.8
                                    text: (choice.modelData.ears ? choice.modelData.ears + "\n" : "") + choice.modelData.rest
                                    color: choice.selected ? Theme.accent : Theme.ink
                                }
                                GraphText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: choice.text
                                    font.pixelSize: 11
                                    color: Theme.muted
                                }
                            }
                        }
                    }
                }
                RowLayout {
                    id: shortcutRow
                    Layout.fillWidth: true
                    Repeater {
                        id: shortcutRepeater
                        model: [
                            {label: "󰆍  Terminal", cmd: ["foot"]},
                            {label: "󰉋  Files", cmd: ["thunar"]},
                            {label: "󰖲  Windows", cmd: ["rofi", "-show", "window"]},
                            {label: "󰸉  Wallpapers", menu: "gallery"},
                            {label: "󰒓  Controls", menu: "controls"},
                            {label: "󰹑  Capture", cmd: ["niri", "msg", "action", "screenshot"]}
                        ]
                        GraphButton {
                            required property var modelData
                            Layout.fillWidth: true
                            text: modelData.label
                            onClicked: {
                                dock.pinned = false;
                                dock.open = false;
                                if (modelData.menu) bar.toggle(modelData.menu);
                                else Quickshell.execDetached(modelData.cmd);
                            }
                        }
                    }
                }
                ConsoleRule { Layout.fillWidth: true; section: "NOW PLAYING" }
                DockMedia {
                    id: dockPlayer
                    Layout.fillWidth: true
                    expanded: dock.requested
                    allowOpen: true
                    sleepingMascot: dockTrigger.sleepingMascot
                }
            }
        }
    }

    WifiDropdown {
        screen: bar.screen
        visible: bar.menu === "wifi"
        topOffset: bar.popupOffset
        rightOffset: 12
        textFont: bar.menuFont
        onCloseRequested: bar.close()
        onNetworkChanged: bar.statusRefresh()
    }
    BatteryDropdown {
        screen: bar.screen
        visible: bar.menu === "battery" && (bar.battery?.isPresent ?? false)
        battery: bar.battery
        topOffset: bar.popupOffset
        rightOffset: 12
        textFont: bar.menuFont
    }
    ControlPanel {
        screen: bar.screen
        visible: bar.menu === "controls" || bar.menu === "notifications"
        showNotifications: bar.menu === "notifications"
        topOffset: bar.popupOffset
        telemetry: bar.telemetry
        onRefresh: bar.statusRefresh()
        onClose: bar.close()
    }

    PanelWindow {
        id: tray
        readonly property real collapsedWidth: Math.max(112, trayRow.implicitWidth + 24)
        visible: bar.menu === "tray" && trayItems.count > 0
        screen: bar.screen
        anchors { top: true; right: true }
        margins { top: bar.popupOffset; right: 12 }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: trayContext.active ? Math.max(264, collapsedWidth) : collapsedWidth
        implicitHeight: trayContext.active ? 71 + trayContext.implicitHeight : 68
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "graph-tray-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        onVisibleChanged: if (!visible) trayContext.dismiss()
        GlassPanel { anchors.fill: parent }
        GraphText {
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 8 }
            color: Theme.accent
            font.bold: true
            text: "┌─ TRAY"
        }
        Row {
            id: trayRow
            anchors {
                top: parent.top
                right: parent.right
                topMargin: 27
                rightMargin: (tray.collapsedWidth - trayRow.implicitWidth) / 2
            }
            spacing: 6
            Repeater {
                id: trayItems
                model: SystemTray.items
                Item {
                    id: trayItem
                    required property var modelData
                    width: 30
                    height: 32
                    Image { anchors.centerIn: parent; width: 21; height: 21; source: trayItem.modelData.icon; fillMode: Image.PreserveAspectFit }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: mouse => {
                            const item = trayItem.modelData;
                            if (mouse.button === Qt.MiddleButton) item.secondaryActivate();
                            else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                                if (item.hasMenu) trayContext.showMenu(item.menu);
                            } else item.activate();
                        }
                        onWheel: wheel => {
                            const delta = wheel.angleDelta;
                            const horizontal = Math.abs(delta.x) > Math.abs(delta.y);
                            trayItem.modelData.scroll(horizontal ? delta.x : delta.y, horizontal);
                        }
                    }
                }
            }
        }
        TrayContextMenu {
            id: trayContext
            anchors { top: trayRow.bottom; left: parent.left; right: parent.right; margins: 10; topMargin: 3 }
            onActionTriggered: bar.close()
        }
    }
}
