pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: popup

    required property UPowerDevice battery
    required property int bottomOffset
    required property int rightOffset
    required property font textFont
    readonly property bool containsPointer: menuHover.hovered
    readonly property int percent: battery ? Math.round(battery.percentage * 100) : 0

    visible: false
    anchors { bottom: true; right: true }
    margins { bottom: popup.bottomOffset; right: popup.rightOffset }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "graph-battery-menu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    implicitWidth: 250
    implicitHeight: content.implicitHeight + 27
    color: "transparent"

    function duration(seconds: real): string {
        const minutes = Math.max(1, Math.round(seconds / 60));
        const hours = Math.floor(minutes / 60);
        return hours > 0 ? hours + "h " + (minutes % 60) + "m" : minutes + "m";
    }

    function batteryStatus(): string {
        if (!battery) return "Battery unavailable";
        switch (battery.state) {
        case UPowerDeviceState.Charging:
            return battery.timeToFull > 0 ? "~" + duration(battery.timeToFull) + " until full" : "Charging · estimating time";
        case UPowerDeviceState.Discharging:
            return battery.timeToEmpty > 0 ? "~" + duration(battery.timeToEmpty) + " remaining" : "On battery · estimating time";
        case UPowerDeviceState.FullyCharged:
            return "Fully charged";
        case UPowerDeviceState.Empty:
            return "Battery empty";
        case UPowerDeviceState.PendingCharge:
            return "Plugged in · waiting to charge";
        default:
            return UPower.onBattery ? "On battery" : "Plugged in";
        }
    }

    GlassPanel {
        anchors.fill: parent
        dense: true
        radius: Theme.panelRadius
    }

    HoverHandler {
        id: menuHover
        parent: popup.contentItem
        blocking: false
    }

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
                title: "BATTERY"
                mood: popup.percent < 20 ? "(ó﹏ò｡)" : "( ˘▿˘ )"
            }
            Text {
                text: popup.percent + "%"
                color: Theme.ink
                font: popup.textFont
            }
        }

        Text {
            text: popup.batteryStatus()
            color: Theme.muted
            font: popup.textFont
        }

        ConsoleRule { Layout.fillWidth: true; section: "POWER PROFILE" }

        ButtonGroup { id: profiles }

        Repeater {
            model: [
                { label: "Power Saver", profile: PowerProfile.PowerSaver },
                { label: "Balanced", profile: PowerProfile.Balanced },
                { label: "Performance", profile: PowerProfile.Performance }
            ]

            delegate: RadioButton {
                id: choice
                required property var modelData
                Layout.fillWidth: true
                visible: modelData.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                text: modelData.label
                checked: PowerProfiles.profile === modelData.profile
                ButtonGroup.group: profiles
                onClicked: PowerProfiles.profile = modelData.profile
                font: popup.textFont
                spacing: 8
                leftPadding: 8

                indicator: Rectangle {
                    x: choice.leftPadding
                    y: (choice.height - height) / 2
                    width: 12
                    height: 12
                    radius: Math.min(width / 2, Theme.cornerRadius)
                    color: "transparent"
                    border.color: choice.checked ? Theme.ink : Theme.muted

                    Rectangle {
                        anchors.centerIn: parent
                        width: 6
                        height: 6
                        radius: Math.min(width / 2, Theme.cornerRadius)
                        color: Theme.ink
                        visible: choice.checked
                    }
                }

                contentItem: Text {
                    leftPadding: choice.indicator.width + choice.spacing
                    text: choice.text
                    color: Theme.ink
                    font: popup.textFont
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: Theme.cornerRadius
                    color: choice.checked ? Theme.wash : choice.hovered ? Theme.wash : Theme.paper
                }
            }
        }
    }
}
