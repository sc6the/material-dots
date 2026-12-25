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
        {key: "classic", name: "Classic", rest: "(•ω•)", closed: "(-ω-)", surprised: "(°ω°)", tired: "(˘ω˘)"},
        {key: "elephant", name: "Elephant", rest: "⊂•し•⊃", closed: "⊂–し–⊃", surprised: "⊂°し°⊃", tired: "⊂˘し˘⊃"},
        {key: "sheep", name: "Sheep", rest: "Ꮚ•ω•Ꮚ", closed: "Ꮚ–ω–Ꮚ", surprised: "Ꮚ°ω°Ꮚ", tired: "Ꮚ˘ω˘Ꮚ"},
        {key: "dog", name: "Dog", rest: "(ᐡ•ﻌ•ᐡ)", closed: "(ᐡ–ﻌ–ᐡ)", surprised: "(ᐡ°ﻌ°ᐡ)", tired: "(ᐡ˘ﻌ˘ᐡ)"},
        {key: "ghost", name: "Ghost", hand: "ᜊ", rest: "ᜊ(•o•ᜊ)", closed: "ᜊ(–o–ᜊ)", surprised: "ᜊ(°o°ᜊ)", tired: "ᜊ(˘o˘ᜊ)"}
    ]
    readonly property var preset: options.find(option => option.key === mascotId) ?? options[0]
    readonly property bool hasEars: !!preset.ears
    readonly property string restingFace: preset.rest
    // Hands are drawn over the face, so they can move while the user types.
    readonly property bool hasHands: !!preset.hand
    property real handBeat: 0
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
    property bool typingServiceAvailable: false
    property string lastKeyboardCount: ""
    onTypingServiceAvailableChanged: lastKeyboardCount = ""
    property bool typingActive: false
    property real typingMix: mood === "typing" ? 1 : 0

    // Wide enough for the typing dots beside the face, with the same room on both sides.
    implicitWidth: Math.max(hasEars ? 100 : 90, Math.ceil(face.implicitWidth) + 40)
    implicitHeight: hasEars ? 28 : 23
    Behavior on typingMix { NumberAnimation { duration: 70; easing.type: Easing.OutQuad } }

    // Keep one part of a face with hands and make the rest see-through, so all layers line up.
    function facePart(text: string, part: int): string {
        const pieces = text.split(preset.hand);
        const all = [pieces[0], preset.hand, pieces[1], preset.hand, pieces[2]];
        return all.map((piece, index) => (part === 0 ? index % 2 === 0 : index === part * 2 - 1)
                       ? piece : `<font color="#00000000">${piece}</font>`).join("");
    }

    SequentialAnimation {
        running: mascot.animate && mascot.hasHands && mascot.typingMix > 0
        loops: Animation.Infinite
        NumberAnimation { target: mascot; property: "handBeat"; from: 0; to: 1; duration: 110; easing.type: Easing.InOutSine }
        NumberAnimation { target: mascot; property: "handBeat"; from: 1; to: 0; duration: 110; easing.type: Easing.InOutSine }
    }

    Repeater {
        model: mascot.hasHands ? 2 : 0
        MaterialText {
            required property int index
            anchors.centerIn: parent
            anchors.verticalCenterOffset: mascot.typingMix * (2 - 6 * (index ? 1 - mascot.handBeat : mascot.handBeat))
            textFormat: Text.StyledText
            text: mascot.facePart(mascot.restingFace, index + 1)
            color: mascot.tint
            Behavior on color { ColorAnimation { duration: 210 } }
        }
    }

    MaterialText {
        id: face
        anchors.centerIn: parent
        anchors.verticalCenterOffset: mascot.hasEars ? 5 : 0
        readonly property string plain: mascot.frame.face ?? mascot.restingFace
        textFormat: mascot.hasHands ? Text.StyledText : Text.PlainText
        text: mascot.hasHands ? mascot.facePart(plain, 0) : plain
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

    MaterialText {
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

    MaterialText {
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

    // The material-typing service counts key presses, leaving out Super, Ctrl and shortcuts that use them.
    FileView {
        id: typingCounter
        path: "/run/material-typing/count"
        printErrors: false
        onLoaded: {
            mascot.typingServiceAvailable = true;
            mascot.countKeys(typingCounter.text().trim());
        }
        onLoadFailed: mascot.typingServiceAvailable = false
    }

    // Without it, IRQ 1 on i8042 laptops still gives keyboard activity, shortcuts included.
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
        onLoaded: if (!mascot.typingServiceAvailable) mascot.countKeys(keyboardCounter.text().trim())
    }

    function countKeys(count: string): void {
        if (!animate || !/^\d+(,\d+)*$/.test(count))
            return;
        if (lastKeyboardCount && lastKeyboardCount !== count) {
            typingActive = true;
            typingBurst.restart();
            wake.stop();
        }
        lastKeyboardCount = count;
    }

    Timer {
        running: mascot.animate && (mascot.typingServiceAvailable || mascot.keyboardCounterAvailable) && !inactivity.isIdle
        repeat: true
        triggeredOnStart: true
        interval: 100
        onTriggered: mascot.typingServiceAvailable ? typingCounter.reload() : keyboardCounter.reload()
    }

    Timer {
        running: mascot.animate && !mascot.typingServiceAvailable
        repeat: true
        interval: 5000
        onTriggered: typingCounter.reload()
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
