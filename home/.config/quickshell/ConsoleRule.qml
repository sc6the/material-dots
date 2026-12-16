import QtQuick
import QtQuick.Layouts

RowLayout {
    id: rule
    property string section
    spacing: 7

    GraphText {
        visible: !!rule.section
        text: "├─ " + rule.section + " "
        color: Theme.muted
        font.pixelSize: 11
        font.bold: true
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: rail.implicitHeight
        clip: true
        GraphText {
            id: rail
            text: "─".repeat(220)
            color: Theme.line
            font.pixelSize: 11
        }
    }

    GraphText { text: "┤"; color: Theme.line; font.pixelSize: 11 }
}
