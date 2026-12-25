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
    readonly property int bottomInset: 6
    readonly property int popupOffset: bottomInset + height + 8
    readonly property bool dropdownOpen: menu !== "" && menu !== "gallery"
    property string selectedMascot: "cat"
    // Name of the menu opened by hovering. Clicking its button clears this, which pins the menu.
    property string hoverMenu: ""
    // Niri focuses on-demand surfaces when they map, so hover menus must not ask for focus.
    readonly property bool menuPinned: menu !== "" && hoverMenu === ""
    readonly property bool menuHovered: networkButton.hovered || controlsButton.hovered || batteryButton.hovered
        || trayButton.hovered || notificationsButton.hovered || wifiMenu.containsPointer
        || batteryMenu.containsPointer || controlsMenu.containsPointer || trayHover.hovered

    Settings {
        id: dockPreferences
        location: Qt.resolvedUrl(Theme.config + "/material-rice/mascot.ini")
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

    function hoverOpen(name: string): void {
        if (menu === name || dock.pinned || menu !== "" && menu !== hoverMenu)
            return;
        dock.open = false;
        hoverMenu = name;
        toggle(name);
        if (hoverClose.running)
            hoverClose.restart();
    }

    function clickMenu(name: string): void {
        if (menu === name && hoverMenu === name)
            hoverMenu = "";
        else
            toggle(name);
    }

    // Keeps the last view while the panel animates closed.
    property bool notificationsView: false

    onMenuChanged: {
        if (menu === "notifications")
            notificationsView = true;
        else if (menu === "controls")
            notificationsView = false;
        if (menu !== hoverMenu)
            hoverMenu = "";
    }

    Timer {
        id: hoverClose
        interval: 270
        running: bar.hoverMenu !== "" && !bar.menuHovered
        onTriggered: bar.close()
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

    anchors { bottom: true; left: true; right: true }
    margins { left: bar.sideInset; right: bar.sideInset; bottom: bar.bottomInset }
    implicitHeight: 40
    WlrLayershell.namespace: "material-bar"
    color: "transparent"

    GlassPanel {
        terminalFrame: false
        color: Qt.alpha(Theme.paper, .83) // same as foot's alpha
        anchors.fill: parent
        radius: Theme.panelRadius
    }

    MouseArea {
        anchors.fill: parent
        enabled: bar.dropdownOpen
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: bar.close()
    }

    RowLayout {
        anchors { left: parent.left; right: dockTrigger.left; top: parent.top; bottom: parent.bottom
                  leftMargin: 5; rightMargin: 14 }
        spacing: 5
        BarButton {
            text: "󰐥"
            Accessible.name: "Session options"
            onClicked: { bar.close(); Quickshell.execDetached([Theme.home + "/.local/bin/material-logout"]); }
        }
        BarButton {
            id: networkButton
            text: bar.telemetry.wired ? "󰈀" : bar.telemetry.wifi ? "󰖩" : "󰖪"
            selected: bar.menu === "wifi"
            Accessible.name: "Network"
            onHoveredChanged: if (hovered) bar.hoverOpen("wifi")
            onClicked: bar.clickMenu("wifi")
        }
        Repeater {
            model: bar.workspaces.filter(w => w.output === (bar.focusedOutput || bar.screen?.name))
                          .sort((a, b) => a.idx - b.idx)
            BarButton {
                id: workspace
                required property var modelData
                text: modelData.name || String(modelData.idx).padStart(2, "0")
                selected: modelData.is_active
                horizontalPadding: 8
                Accessible.name: "Workspace " + text

                contentItem: Item {
                    implicitWidth: Math.max(19, indexLabel.implicitWidth)
                    implicitHeight: indexLabel.implicitHeight + 6

                    MaterialText {
                        id: indexLabel
                        anchors.centerIn: parent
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

                background: Highlight {
                    strength: workspace.highlightStrength
                    active: workspace.hovered || workspace.visualFocus
                    pressed: workspace.down
                    focused: workspace.visualFocus
                }

                onClicked: Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(modelData.idx)])
            }
        }
        MaterialText { text: "│"; color: Theme.line }
        MaterialText {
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
            onHoveredChanged: {
                if (!hovered) return;
                if (bar.hoverMenu) bar.close();
                if (!bar.menu) dock.open = true;
            }
        }
    }

    Row {
        id: modules
        anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
        spacing: 3
        BarButton {
            visible: bar.width >= 970
            text: "󰍛 " + (bar.telemetry.memory !== undefined ? bar.telemetry.memory + "%" : "—")
            Accessible.name: "System monitor"
            onClicked: Quickshell.execDetached(["foot", Theme.home + "/.local/bin/material-btop"])
        }
        BarButton {
            id: controlsButton
            text: bar.outputAudio?.muted ? "󰖁" : (bar.outputAudio ? "󰕾 " + Math.round(bar.outputAudio.volume * 100) + "%" : "󰕾")
            Accessible.name: "Audio and brightness"
            selected: bar.menu === "controls"
            onHoveredChanged: if (hovered) bar.hoverOpen("controls")
            onClicked: bar.clickMenu("controls")
        }
        BarButton {
            id: batteryButton
            visible: bar.battery?.isPresent ?? false
            text: "󰁹 " + Math.round((bar.battery?.percentage ?? 0) * 100) + "%"
            selected: bar.menu === "battery"
            Accessible.name: "Battery and power profiles"
            onHoveredChanged: if (hovered) bar.hoverOpen("battery")
            onClicked: bar.clickMenu("battery")
        }
        BarButton {
            id: trayButton
            visible: trayItems.count > 0
            text: "󰍜 " + trayItems.count
            selected: bar.menu === "tray"
            Accessible.name: "System tray"
            onHoveredChanged: if (hovered) bar.hoverOpen("tray")
            onClicked: bar.clickMenu("tray")
        }
        BarButton {
            id: notificationsButton
            text: "󰂚" + (bar.telemetry.notifications ? " " + bar.telemetry.notifications : "")
            Accessible.name: "Notifications"
            onHoveredChanged: if (hovered) bar.hoverOpen("notifications")
            onClicked: bar.clickMenu("notifications")
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: dismissLayer
            required property var modelData
            screen: modelData
            visible: bar.dropdownOpen && bar.hoverMenu === ""
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "material-menu-dismiss"
            color: "transparent"
            // Leave the bar's buttons clickable while a dropdown is open.
            mask: Region {
                intersection: Intersection.Xor
                x: bar.sideInset
                y: dismissLayer.height - bar.bottomInset - bar.height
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

    MenuPopup {
        id: dock
        property bool pinned: false
        property bool open: false
        // The picker shown under the clock: "mascot", "font" or none. One value, so opening one closes the other.
        property string picker: ""
        readonly property var pickerOptions: picker === "font" ? Theme.fontPacks : picker === "mascot" ? dockTrigger.mascotOptions : []

        function closePicker(): void {
            const button = picker === "font" ? fontButton : mascotButton;
            picker = "";
            if (pinned) button.forceActiveFocus();
        }

        readonly property bool requested: open && bar.menu === ""
        shown: requested
        side: "center"
        edgeOffset: bar.popupOffset
        screen: bar.screen
        panelWidth: Math.min(660, (screen?.width ?? 684) - 48)
        panelHeight: dockContents.implicitHeight + 32
        WlrLayershell.namespace: "material-dock"
        WlrLayershell.keyboardFocus: pinned && requested ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        onVisibleChanged: if (!visible) picker = ""

        HoverHandler { id: dockHover }
        Timer {
            interval: 270
            running: dock.open && !dock.pinned && !dockTriggerHover.hovered && !dockHover.hovered && !dockPlayer.choosingAudio
            onTriggered: dock.open = false
        }

        Item {
            anchors.fill: parent
            Keys.onEscapePressed: {
                if (dock.picker) {
                    dock.closePicker();
                } else if (dock.pinned) {
                    bar.toggleDock();
                }
            }
            ColumnLayout {
                id: dockContents
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                spacing: 12
                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.max(dockClock.implicitHeight, mascotButton.implicitHeight)

                    Row {
                        anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
                        spacing: 14
                        MaterialText {
                            id: dockClock
                            text: Qt.formatDateTime(bar.now, "HH:mm")
                            font.pixelSize: 32
                            font.bold: true
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            MaterialText {
                                text: Qt.formatDateTime(bar.now, "dddd")
                                color: Theme.accent
                                font.pixelSize: 13
                                font.bold: true
                            }
                            MaterialText {
                                text: Qt.formatDateTime(bar.now, "d MMMM")
                                color: Theme.muted
                                font.pixelSize: 13
                            }
                        }
                    }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 5

                        MaterialText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: dock.pinned
                            text: "󰐃"
                            color: Theme.muted
                            Accessible.name: "Dock pinned"
                        }
                        MaterialButton {
                            id: fontButton
                            text: "Aa"
                            hint: Accessible.name
                            selected: dock.picker === "font"
                            Accessible.name: "Choose font"
                            onClicked: dock.picker = selected ? "" : "font"
                        }
                        MaterialButton {
                            id: mascotButton
                            text: "󰄛"
                            hint: Accessible.name
                            selected: dock.picker === "mascot"
                            Accessible.name: "Choose dock mascot"
                            onClicked: dock.picker = selected ? "" : "mascot"
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    visible: dock.picker !== ""
                    enabled: visible
                    columns: dock.width < 550 ? 2 : 4
                    uniformCellWidths: true
                    columnSpacing: 7
                    rowSpacing: 5
                    // Resize the dock surface once per toggle. Fade only the picker.
                    opacity: dock.picker ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutQuad } }

                    Repeater {
                        model: dock.pickerOptions
                        MaterialButton {
                            id: choice
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 62
                            text: modelData.name
                            // Fonts have no face to draw.
                            readonly property bool isFont: !modelData.rest
                            readonly property string key: isFont ? modelData.name : modelData.key
                            selected: (isFont ? Theme.fontPack : bar.selectedMascot) === key
                            Accessible.checkable: true
                            Accessible.checked: choice.selected
                            onClicked: {
                                if (isFont) Quickshell.execDetached([Theme.cli, "font", key]);
                                else bar.selectMascot(key);
                                dock.closePicker();
                            }
                            contentItem: ColumnLayout {
                                spacing: 2
                                MaterialText {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.preferredHeight: 28
                                    horizontalAlignment: Text.AlignHCenter
                                    lineHeight: 0.8
                                    text: choice.isFont ? "Aa"
                                          : (choice.modelData.ears ? choice.modelData.ears + "\n" : "") + choice.modelData.rest
                                    font.family: choice.isFont ? choice.modelData.ui : Theme.family
                                    font.pixelSize: choice.isFont ? 22 : 16
                                    color: choice.selected ? Theme.accent : Theme.ink
                                }
                                MaterialText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: choice.text
                                    font.pixelSize: 11
                                    color: Theme.muted
                                }
                            }
                        }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: dock.width < 400 ? 2 : 4
                    uniformCellWidths: true
                    columnSpacing: 8
                    rowSpacing: 8
                    Repeater {
                        id: shortcutRepeater
                        model: [
                            {icon: "󰉋", label: "Files", cmd: ["thunar"]},
                            {icon: "󰖲", label: "Windows", cmd: ["rofi", "-show", "window"]},
                            {icon: "󰸉", label: "Wallpapers", menu: "gallery"},
                            {icon: "󰒓", label: "Controls", menu: "controls"},
                            {icon: "󰖟", label: "Browser", cmd: ["librewolf"]},
                            {icon: "󰙯", label: "Discord", cmd: ["vesktop"]},
                            {icon: "󰓇", label: "Spotify", cmd: ["spotify-launcher"]},
                            {icon: "󰍛", label: "System", cmd: ["foot", Theme.home + "/.local/bin/material-btop"]}
                        ]
                        MaterialButton {
                            id: shortcut
                            required property var modelData
                            Layout.fillWidth: true
                            text: modelData.label
                            implicitHeight: 72
                            contentItem: Item {
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    MaterialText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: shortcut.modelData.icon
                                        color: Theme.accent
                                        font.pixelSize: 24
                                    }
                                    MaterialText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: shortcut.text
                                        font.pixelSize: 12
                                    }
                                }
                            }
                            onClicked: {
                                dock.pinned = false;
                                dock.open = false;
                                if (modelData.menu) bar.toggle(modelData.menu);
                                else Quickshell.execDetached(modelData.cmd);
                            }
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: dockPlayer.implicitHeight + 20
                    radius: Theme.cornerRadius
                    color: Qt.alpha(Theme.wash, .5)
                    border.width: 0
                    DockMedia {
                        id: dockPlayer
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        expanded: dock.requested
                        allowOpen: true
                        sleepingMascot: dockTrigger.sleepingMascot
                    }
                }
            }
        }
    }

    WifiDropdown {
        id: wifiMenu
        screen: bar.screen
        shown: bar.menu === "wifi"
        bottomOffset: bar.popupOffset
        leftOffset: 12
        textFont: bar.menuFont
        onCloseRequested: bar.close()
        onNetworkChanged: bar.statusRefresh()
        onPasswordNetworkChanged: if (passwordNetwork) bar.hoverMenu = ""
    }
    BatteryDropdown {
        id: batteryMenu
        screen: bar.screen
        shown: bar.menu === "battery" && (bar.battery?.isPresent ?? false)
        battery: bar.battery
        bottomOffset: bar.popupOffset
        rightOffset: 12
        textFont: bar.menuFont
    }
    ControlPanel {
        id: controlsMenu
        acceptsFocus: bar.menuPinned
        screen: bar.screen
        shown: bar.menu === "controls" || bar.menu === "notifications"
        showNotifications: bar.notificationsView
        bottomOffset: bar.popupOffset
        telemetry: bar.telemetry
        onRefresh: bar.statusRefresh()
        onClose: bar.close()
    }

    MenuPopup {
        id: tray
        readonly property real collapsedWidth: Math.max(112, trayRow.implicitWidth + 24)
        shown: bar.menu === "tray" && trayItems.count > 0
        screen: bar.screen
        side: "right"
        edgeOffset: bar.popupOffset
        panelWidth: trayContext.active ? Math.max(264, collapsedWidth) : collapsedWidth
        panelHeight: trayContext.active ? 71 + trayContext.implicitHeight : 68
        WlrLayershell.namespace: "material-tray-menu"
        WlrLayershell.keyboardFocus: bar.menuPinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        onVisibleChanged: if (!visible) trayContext.dismiss()
        HoverHandler { id: trayHover }
        MaterialText {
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
