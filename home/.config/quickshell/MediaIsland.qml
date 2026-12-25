pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Io

MaterialButton {
    id: island
    required property var player
    required property int outputId
    required property real maximumWidth
    required property bool charging
    required property bool lowBattery
    required property string mascotId
    readonly property var mascotOptions: mascot.options
    readonly property string sleepingMascot: mascot.preset.closed
    readonly property real restingWidth: mascot.implicitWidth + leftPadding + rightPadding
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string track: player?.trackTitle || player?.identity || "Playing"
    readonly property url artwork: player?.trackArtUrl ?? ""
    readonly property var silent: [0, 0, 0, 0, 0, 0]
    property var levels: silent
    property string displayedTrack: ""
    property url displayedArtwork: ""
    property real playbackMix: playing ? 1 : 0
    property real mediaWidth: Math.max(restingWidth, Math.min(maximumWidth, Math.max(180, title.implicitWidth + 90)))
    Accessible.name: playing ? "Now playing: " + track + ". Open command dock" : "Command dock"
    implicitHeight: Math.max(33, mascot.implicitHeight + topPadding + bottomPadding)
    implicitWidth: restingWidth + (mediaWidth - restingWidth) * playbackMix
    padding: 4
    horizontalPadding: 9

    Behavior on playbackMix { NumberAnimation { duration: 270; easing.type: Easing.InOutCubic } }
    Behavior on mediaWidth {
        enabled: island.playbackMix > 0.95
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    function rememberMedia(): void {
        if (playing) {
            displayedTrack = track;
            displayedArtwork = artwork;
        }
    }

    onPlayingChanged: {
        reconnect.stop();
        spectrum.running = playing;
        if (playing)
            rememberMedia();
        else
            levels = silent;
    }

    onTrackChanged: rememberMedia()
    onArtworkChanged: rememberMedia()
    Component.onCompleted: rememberMedia()

    onOutputIdChanged: {
        if (playing) {
            spectrum.running = false;
            reconnect.restart();
        }
    }

    Timer {
        id: reconnect
        interval: 950
        onTriggered: spectrum.running = island.playing
    }

    Process {
        id: spectrum
        command: [Theme.home + "/.local/bin/material-spectrum"]
        Component.onCompleted: running = island.playing
        stdout: SplitParser {
            onRead: line => {
                if (island.playing)
                    island.levels = line.split(" ").map(Number);
            }
        }
        onExited: {
            island.levels = island.silent;
            if (island.playing)
                reconnect.restart();
        }
    }

    background: null

    contentItem: Item {
        clip: true

        DockMascot {
            id: mascot
            anchors.centerIn: parent
            animate: island.visible && island.playbackMix < 0.62
            charging: island.charging
            lowBattery: island.lowBattery
            mascotId: island.mascotId
            opacity: Math.max(0, 1 - island.playbackMix * 1.8)
            transform: Translate { y: -3 * island.playbackMix }
        }

        Rectangle {
            id: titleMask
            width: viewport.width
            height: viewport.height
            visible: false
            layer.enabled: viewport.overflow
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: titleRun.x < -1 ? "transparent" : "white" }
                GradientStop { position: Math.min(0.25, 8 / Math.max(1, titleMask.width)); color: "white" }
                GradientStop { position: Math.max(0.75, 1 - 11 / Math.max(1, titleMask.width)); color: "white" }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        RowLayout {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 4 * (1 - island.playbackMix)
            width: Math.max(0, island.mediaWidth - island.leftPadding - island.rightPadding)
            height: parent.height
            spacing: 7
            opacity: Math.max(0, (island.playbackMix - 0.33) / 0.67)

            Item {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                clip: true

                MaterialText {
                    anchors.centerIn: parent
                    text: "󰎈"
                    font.pixelSize: 16
                    color: Theme.accent
                }
                Image {
                    anchors.fill: parent
                    source: island.displayedArtwork
                    sourceSize: Qt.size(48, 48)
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                }
            }

            Item {
                id: viewport
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                readonly property bool overflow: title.implicitWidth > width
                layer.enabled: overflow
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: titleMask
                }

                Row {
                    id: titleRun
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 24
                    MaterialText {
                        id: title
                        text: island.displayedTrack
                        color: island.visualFocus ? Theme.accent : Theme.ink
                        font.bold: true

                        Behavior on text {
                            enabled: island.playbackMix > 0.97
                            SequentialAnimation {
                                id: titleSwap
                                NumberAnimation { target: titleRun; property: "opacity"; to: 0; duration: 75 }
                                PropertyAction {}
                                NumberAnimation { target: titleRun; property: "opacity"; to: 1; duration: 155 }
                            }
                        }
                    }
                    MaterialText {
                        visible: viewport.overflow
                        text: title.text
                        font: title.font
                        color: title.color
                    }
                }

                SequentialAnimation {
                    running: island.playbackMix > 0.97 && viewport.overflow && viewport.width > 0 && !titleSwap.running
                    loops: Animation.Infinite
                    onStopped: titleRun.x = 0
                    PauseAnimation { duration: 1100 }
                    NumberAnimation {
                        target: titleRun
                        property: "x"
                        from: 0
                        to: -(title.implicitWidth + titleRun.spacing)
                        duration: Math.max(1000, Math.round((title.implicitWidth + titleRun.spacing) * 23))
                    }
                    PropertyAction { target: titleRun; property: "x"; value: 0 }
                }
            }

            Row {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredHeight: 18
                spacing: 2
                Repeater {
                    model: island.silent.length
                    Rectangle {
                        required property int index
                        anchors.bottom: parent.bottom
                        width: 4
                        height: 2 + 2 * Math.round(8 * (island.levels[index] || 0))
                        radius: 1
                        color: index < 3 ? Theme.accent : Theme.second
                        Behavior on height { NumberAnimation { duration: 95; easing.type: Easing.OutQuad } }
                    }
                }
            }
        }
    }
}
