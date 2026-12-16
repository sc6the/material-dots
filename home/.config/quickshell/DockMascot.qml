pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import Quickshell.Wayland

Item {
    id: mascot
    required property bool animate
    required property bool charging
    required property bool lowBattery
    required property string mascotId
    readonly property var options: [
        {key: "cat", name: "Cat", ears: "/\\_/\\", rest: "(=•ω•=)", closed: "(=–ω–=)",
         surprised: "(=°ω°=)", tired: "(=˘ω˘=)"},
        {key: "bunny", name: "Bunny", ears: "(\\_/)", rest: "(˶•×•˶)", closed: "(˶–×–˶)",
         surprised: "(˶°×°˶)", tired: "(˶˘×˘˶)"},
        {key: "bear", name: "Bear", rest: "ʕ•ᴥ•ʔ", closed: "ʕ–ᴥ–ʔ", surprised: "ʕ°ᴥ°ʔ", tired: "ʕ˘ᴥ˘ʔ"},
        {key: "classic", name: "Classic", rest: "(•ω•)", closed: "(-ω-)", surprised: "(°ω°)", tired: "(˘ω˘)"}
    ]
    readonly property var preset: options.find(option => option.key === mascotId) ?? options[0]
    readonly property bool hasEars: !!preset.ears
    readonly property string restingFace: preset.rest
    readonly property string mood: inactivity.isIdle ? "asleep" : typingActive ? "typing" : wake.running ? "waking"
                                   : charging ? "charging" : lowBattery ? "lowBattery" : "awake"
    readonly property var animations: ({
        awake: [
            {hold: 4400},
            {face: preset.closed, hold: 185}
        ],
        asleep: [
            {face: preset.closed, hold: 900},
            {face: preset.closed, detail: "z", hold: 800},
            {face: preset.closed, detail: "zZ", hold: 1100}
        ],
        waking: [
            {face: preset.surprised, hold: 290},
            {face: preset.tired, hold: 510},
            {hold: 600}
        ],
        typing: [
            {hold: 200}, {hold: 200}, {hold: 200}
        ],
        charging: [
            {detail: "+", hold: 1760},
            {detail: "✧", hold: 480}
        ],
        lowBattery: [
            {face: preset.tired, hold: 2400},
            {face: preset.tired, detail: "…", hold: 760}
        ]
    })
    readonly property var frames: animations[mood]
    readonly property var frame: frames[frameIndex % frames.length]
    readonly property color tint: mood === "asleep" ? Theme.muted
                                  : mood === "lowBattery" ? Theme.danger : Theme.accent
    property int frameIndex: 0
    property bool keyboardCounterAvailable: false
    property string lastKeyboardCount: ""
    property bool typingActive: false
    property real typingMix: mood === "typing" ? 1 : 0

    implicitWidth: hasEars ? 100 : 90
    implicitHeight: hasEars ? 28 : 23
    Behavior on typingMix { NumberAnimation { duration: 70; easing.type: Easing.OutQuad } }

    GraphText {
        id: face
        anchors.centerIn: parent
        anchors.verticalCenterOffset: mascot.hasEars ? 5 : 0
        text: mascot.frame.face ?? mascot.restingFace
        color: mascot.tint
        Behavior on color { ColorAnimation { duration: 210 } }

        Behavior on text {
            enabled: mascot.animate
            SequentialAnimation {
                NumberAnimation { target: face; property: "opacity"; to: 0.28; duration: 65 }
                PropertyAction {}
                NumberAnimation { target: face; property: "opacity"; to: 1; duration: 95 }
            }
        }
    }

    GraphText {
        id: ears
        anchors { horizontalCenter: face.horizontalCenter; bottom: face.top; bottomMargin: -5 }
        visible: mascot.hasEars
        text: mascot.preset.ears ?? ""
        font.pixelSize: 11
        color: mascot.tint
        opacity: 0.9
        transform: Rotation {
            origin.x: ears.width / 2
            origin.y: ears.height
            angle: mascot.mood === "awake" && mascot.frameIndex === 1 ? -7 : 0
            Behavior on angle { NumberAnimation { duration: 140; easing.type: Easing.InOutSine } }
        }
    }

    GraphText {
        anchors { left: face.right; leftMargin: 3; verticalCenter: face.verticalCenter }
        text: mascot.frame.detail ?? ""
        font.pixelSize: 10
        color: mascot.mood === "charging" ? Theme.second : mascot.tint
        opacity: text ? 1 - mascot.typingMix : 0
        Behavior on opacity { NumberAnimation { duration: 145 } }
    }

    Row {
        anchors { left: face.right; leftMargin: 4; verticalCenter: face.verticalCenter }
        spacing: 2
        opacity: mascot.typingMix

        Repeater {
            model: 3
            Rectangle {
                required property int index
                width: 3
                height: 3
                radius: 1
                color: Theme.second
                opacity: mascot.frameIndex === index ? 1 : 0.24
                Behavior on opacity { NumberAnimation { duration: 155 } }
            }
        }
    }

    onMoodChanged: resetFrames()
    onAnimateChanged: {
        lastKeyboardCount = "";
        typingBurst.stop();
        typingActive = false;
        resetFrames();
    }

    function resetFrames(): void {
        frameIndex = 0;
        if (nextFrame.running)
            nextFrame.restart();
    }

    IdleMonitor {
        id: inactivity
        timeout: 60
        respectInhibitors: false
        onIsIdleChanged: {
            if (isIdle)
                wake.stop();
            else if (!mascot.typingActive)
                wake.restart();
        }
    }

    Timer {
        id: wake
        interval: 1400
    }

    // On i8042 laptops IRQ 1 provides aggregate keyboard activity only.
    FileView {
        id: keyboardDriver
        path: "/sys/kernel/irq/1/actions"
        printErrors: false
        onLoaded: mascot.keyboardCounterAvailable = keyboardDriver.text().trim() === "i8042"
    }

    FileView {
        id: keyboardCounter
        path: mascot.keyboardCounterAvailable ? "/sys/kernel/irq/1/per_cpu_count" : ""
        printErrors: false
        onLoaded: {
            if (!mascot.animate)
                return;
            const count = keyboardCounter.text().trim();
            if (!/^\d+(,\d+)*$/.test(count))
                return;
            if (mascot.lastKeyboardCount && mascot.lastKeyboardCount !== count) {
                mascot.typingActive = true;
                typingBurst.restart();
                wake.stop();
            }
            mascot.lastKeyboardCount = count;
        }
    }

    Timer {
        running: mascot.animate && mascot.keyboardCounterAvailable && !inactivity.isIdle
        repeat: true
        triggeredOnStart: true
        interval: 100
        onTriggered: keyboardCounter.reload()
    }

    Timer {
        id: typingBurst
        interval: 240
        onTriggered: mascot.typingActive = false
    }

    Timer {
        id: nextFrame
        running: mascot.animate
        repeat: true
        interval: mascot.frame.hold
        onTriggered: mascot.frameIndex = (mascot.frameIndex + 1) % mascot.frames.length
    }
}
