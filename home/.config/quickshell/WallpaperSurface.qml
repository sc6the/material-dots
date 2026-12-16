import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: surface
    required property ShellScreen modelData
    readonly property string motionStatus: !Theme.palette.motion ? "" : Theme.motionPaused ? "paused"
        : motionLayer.item?.playbackError ? "error" : motionLayer.item?.ready && motionLayer.item?.playing ? "playing" : "starting"
    readonly property string motionError: motionLayer.item?.playbackError ?? ""
    readonly property int motionPosition: motionLayer.item?.position ?? 0

    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "graph-wallpaper"
    mask: Region {}
    color: Theme.paper

    Item {
        id: layers
        anchors.fill: parent
        property int active: -1
        function updateWallpaper() {
            const wallpaper = Theme.palette.wallpaper || Quickshell.shellPath("graph.png");
            const next = active === 0 ? overlay : base;
            if ((active === 0 && String(base.source) === wallpaper)
                    || (active === 1 && String(overlay.source) === wallpaper))
                return;
            next.source = wallpaper;
        }
        Component.onCompleted: updateWallpaper()
        Connections {
            target: Theme
            function onPaletteChanged() { layers.updateWallpaper(); }
        }

        Image {
            id: base
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: Math.ceil(width * surface.modelData.devicePixelRatio)
            onStatusChanged: if (status === Image.Ready && layers.active !== 0) layers.active = 0
        }

        Image {
            id: overlay
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: Math.ceil(width * surface.modelData.devicePixelRatio)
            opacity: layers.active === 1 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 430; easing.type: Easing.InOutCubic } }
            onStatusChanged: if (status === Image.Ready && layers.active !== 1) layers.active = 1
        }
        Loader {
            id: motionLayer
            anchors.fill: parent
            active: !!Theme.palette.motion && !Theme.motionPaused
            sourceComponent: MotionWallpaper {
                clip: Theme.palette.motion || ""
            }
            opacity: item?.ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
        }
    }
}
