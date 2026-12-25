import QtQuick
import QtQuick.Effects

// Flat highlight shared by every button and row: faint black that fades out past the edges.
RectangularShadow {
    id: highlight
    property bool active: false
    property real strength: .22
    property bool pressed: false
    property bool focused: false
    radius: Theme.cornerRadius
    spread: 0
    blur: 0
    color: Qt.rgba(0, 0, 0, pressed ? strength + .1 : active ? strength : 0)
    Behavior on color { ColorAnimation { duration: 130 } }

    // Outline for keyboard focus only.
    Rectangle {
        anchors.fill: parent
        visible: highlight.focused
        radius: highlight.radius
        color: "transparent"
        border.color: Theme.accent
    }
}
