import QtQuick
import QtMultimedia

Item {
    id: motion
    required property url clip
    property bool ready: false
    property string playbackError: ""
    readonly property bool playing: player.playbackState === MediaPlayer.PlayingState
    readonly property int position: player.position

    onClipChanged: {
        ready = false;
        playbackError = "";
    }

    Timer {
        interval: 8000
        running: !!String(motion.clip) && !motion.ready && !motion.playbackError
        onTriggered: motion.playbackError = "No video frames received. Pause and resume to retry."
    }

    VideoOutput {
        id: video
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }

    Connections {
        target: video.videoSink
        function onVideoFrameChanged() {
            if (player.playbackState === MediaPlayer.PlayingState && !player.error) {
                motion.ready = true;
                motion.playbackError = "";
            }
        }
    }

    MediaPlayer {
        id: player
        source: motion.clip
        loops: MediaPlayer.Infinite
        videoOutput: video
        onSourceChanged: if (String(source)) Qt.callLater(play)
        Component.onCompleted: if (String(source)) Qt.callLater(play)
        onErrorOccurred: (error, description) => {
            motion.ready = false;
            motion.playbackError = description || "Could not decode this video.";
            console.warn("Material motion wallpaper:", description);
        }
    }
}
