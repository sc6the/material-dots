import QtQuick

Rectangle {
    property bool dense: false
    property bool terminalFrame: true
    color: dense ? Theme.sheet : Theme.glass
    radius: Theme.cornerRadius
    border.color: Theme.line
    border.width: 1
    GraphText {
        visible: parent.terminalFrame
        anchors { top: parent.top; right: parent.right; margins: 4 }
        text: "┐"
        color: Theme.line
        font.pixelSize: 10
    }

    GraphText {
        visible: parent.terminalFrame
        anchors { bottom: parent.bottom; left: parent.left; margins: 4 }
        text: "└"
        color: Theme.line
        font.pixelSize: 10
    }

    GraphText {
        visible: parent.terminalFrame
        anchors { bottom: parent.bottom; right: parent.right; margins: 4 }
        text: "┘"
        color: Theme.line
        font.pixelSize: 10
    }
    Behavior on color { ColorAnimation { duration: 260 } }
}
