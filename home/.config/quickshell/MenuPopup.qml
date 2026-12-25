import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// A bar menu that grows up out of the bar. The surface itself never resizes: the panel
// animates inside it, and the compositor blurs only the region the panel covers.
PanelWindow {
    id: popup
    property bool shown: false
    property string side: "right"
    property int sideOffset: 12
    property int edgeOffset: 0
    property real panelWidth: 300
    property real panelHeight: 100
    property bool dense: false
    default property alias content: body.data

    readonly property int shadowPad: 24
    readonly property int leftPad: side === "left" ? sideOffset : shadowPad
    readonly property int rightPad: side === "right" ? sideOffset : shadowPad
    property real reveal: shown ? 1 : 0
    property real settledHeight: panelHeight

    Behavior on reveal {
        NumberAnimation { duration: popup.shown ? 240 : 160; easing.type: Easing.OutCubic }
    }
    Behavior on settledHeight {
        enabled: popup.reveal === 1
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    visible: shown || reveal > 0
    anchors { bottom: true; left: side === "left"; right: side === "right" }
    margins.bottom: edgeOffset - shadowPad
    implicitWidth: panelWidth + leftPad + rightPad
    implicitHeight: Math.min((screen?.height ?? 720) - edgeOffset, Math.max(640, panelHeight + 80)) + shadowPad
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay

    mask: Region {
        x: frame.x
        y: frame.y
        width: popup.shown ? frame.width : 0
        height: frame.height
    }
    BackgroundEffect.blurRegion: Region {
        x: frame.x
        y: frame.y
        width: frame.width
        height: frame.height
        radius: Theme.panelRadius
    }

    // Shadow with the panel's shape cut out, so it doesn't darken the glass.
    Item {
        id: shadow
        anchors.fill: parent
        layer.enabled: true
        visible: false
        RectangularShadow {
            x: frame.x
            y: frame.y
            width: frame.width
            height: frame.height
            radius: Theme.panelRadius
            offset.y: 6
            blur: 26
            spread: 2
            color: Qt.rgba(0, 0, 0, .6 * popup.reveal)
        }
    }
    Item {
        id: cutout
        anchors.fill: parent
        layer.enabled: true
        visible: false
        Rectangle {
            x: frame.x
            y: frame.y
            width: frame.width
            height: frame.height
            radius: Theme.panelRadius
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: shadow
        autoPaddingEnabled: false
        maskEnabled: true
        maskInverted: true
        maskSource: cutout
        maskThresholdMin: .5
        maskSpreadAtMin: 1
    }

    Item {
        id: frame
        x: popup.leftPad
        y: popup.height - popup.shadowPad - height
        width: popup.panelWidth
        height: Math.round(popup.settledHeight * popup.reveal)
        clip: true

        GlassPanel {
            anchors.fill: parent
            dense: popup.dense
        }
        Item {
            id: body
            width: parent.width
            height: popup.panelHeight
            opacity: popup.reveal
        }
    }
}
