pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

ColumnLayout {
    id: media
    property bool expanded: true
    property bool allowOpen: false
    property string sleepingMascot: "(－ω－)"
    readonly property bool choosingAudio: audioPicker.visible
    property string selectedAddress: ""
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.address === selectedAddress)
        ?? players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property var playingPlayer: player?.isPlaying ? player : players.find(p => p.isPlaying) ?? null
    property real playhead: 0
    readonly property bool scrubbing: scrub.pressed

    function readPosition(): void { playhead = player?.position ?? 0; }
    function cycle(): void {
        const index = players.indexOf(player);
        selectedAddress = players[(index + 1) % players.length]?.address ?? "";
    }
    function timestamp(seconds: real): string {
        const whole = Math.max(0, Math.floor(seconds));
        const remain = whole % 60;
        return Math.floor(whole / 60) + ":" + (remain < 10 ? "0" : "") + remain;
    }
    onPlayerChanged: readPosition()
    onExpandedChanged: if (expanded) readPosition()
    spacing: 5

    FileDialog {
        id: audioPicker
        title: "Open tracks"
        fileMode: FileDialog.OpenFiles
        nameFilters: ["Audio (*.flac *.mp3 *.m4a *.aac *.ogg *.opus *.wav *.m3u *.m3u8)", "All files (*)"]
        onAccepted: {
            const paths = selectedFiles.map(url => decodeURIComponent(String(url).replace(/^file:\/\//, "")));
            if (paths.length)
                Quickshell.execDetached(["mpv", "--force-window=no", "--audio-display=no", "--", ...paths]);
        }
    }

    Timer {
        interval: 500
        repeat: true
        running: media.expanded && !!media.player
        onTriggered: if (!scrub.pressed) media.readPosition()
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 9
        Rectangle {
            Layout.preferredWidth: 46
            Layout.preferredHeight: 46
            radius: Theme.cornerRadius
            color: artworkHover.hovered ? Theme.surface : Theme.wash
            border.width: 0
            clip: true
            MaterialText { anchors.centerIn: parent; text: "󰓇"; color: Theme.accent; font.pixelSize: 23 }
            Image {
                anchors.fill: parent
                source: media.player?.trackArtUrl ?? ""
                asynchronous: true
                sourceSize.width: 96
                sourceSize.height: 96
                fillMode: Image.PreserveAspectCrop
            }
            HoverHandler {
                id: artworkHover
                cursorShape: media.player?.canRaise ? Qt.PointingHandCursor : Qt.ArrowCursor
            }
            TapHandler { enabled: media.player?.canRaise ?? false; onTapped: media.player.raise() }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            MaterialText {
                Layout.fillWidth: true
                text: media.player?.trackTitle || "Nothing playing  " + media.sleepingMascot + " zZ"
                elide: Text.ElideRight
                font.bold: true
            }
            MaterialText {
                Layout.fillWidth: true
                text: media.player?.trackArtist || media.player?.identity || "Play something to start"
                color: Theme.muted
                elide: Text.ElideRight
            }
        }
        MaterialButton {
            visible: media.allowOpen
            text: "󰝚 ＋"
            Accessible.name: "Open audio files"
            hint: Accessible.name
            onClicked: audioPicker.open()
        }
        MaterialButton {
            visible: media.players.length > 1
            text: "󰓩"
            Accessible.name: "Switch media player"
            hint: Accessible.name
            onClicked: media.cycle()
        }
        MaterialButton {
            text: "󰒮"
            Accessible.name: "Previous track"
            hint: Accessible.name
            enabled: media.player?.canGoPrevious ?? false
            onClicked: media.player.previous()
        }
        MaterialButton {
            text: media.player?.isPlaying ? "󰏤" : "󰐊"
            Accessible.name: media.player?.isPlaying ? "Pause" : "Play"
            hint: Accessible.name
            selected: media.player?.isPlaying ?? false
            enabled: media.player?.canTogglePlaying ?? false
            onClicked: media.player.togglePlaying()
        }
        MaterialButton {
            text: "󰒭"
            Accessible.name: "Next track"
            hint: Accessible.name
            enabled: media.player?.canGoNext ?? false
            onClicked: media.player.next()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: media.player?.lengthSupported ?? false
        MaterialText {
            text: media.timestamp(scrub.value)
            color: Theme.muted
        }
        MaterialSlider {
            id: scrub
            Layout.fillWidth: true
            Accessible.name: "Seek track"
            to: Math.max(1, media.player?.length ?? 0)
            value: media.playhead
            enabled: media.player?.canSeek ?? false
            function commit(): void {
                if (media.player?.canSeek) {
                    media.player.position = value;
                    media.playhead = value;
                }
            }
            onMoved: if (!pressed) commit()
            onPressedChanged: if (!pressed) Qt.callLater(commit)
        }
        MaterialText {
            text: media.timestamp(media.player?.length ?? 0)
            color: Theme.muted
        }
    }
}
