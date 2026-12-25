import QtQuick

Rectangle {
    property bool dense: false
    property bool terminalFrame: false
    color: dense ? Theme.sheet : Theme.glass
    radius: Theme.panelRadius
    border.width: 0
    MaterialText {
        visible: parent.terminalFrame
        anchors { top: parent.top; right: parent.right; margins: 4 }
        text: "┐"
        color: Theme.line
        font.pixelSize: 10
    }

    MaterialText {
        visible: parent.terminalFrame
        anchors { bottom: parent.bottom; left: parent.left; margins: 4 }
        text: "└"
        color: Theme.line
        font.pixelSize: 10
    }

    MaterialText {
        visible: parent.terminalFrame
        anchors { bottom: parent.bottom; right: parent.right; margins: 4 }
        text: "┘"
        color: Theme.line
        font.pixelSize: 10
    }
    Behavior on color { ColorAnimation { duration: 260 } }
}
