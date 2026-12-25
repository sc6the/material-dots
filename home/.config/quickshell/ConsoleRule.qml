import QtQuick
import QtQuick.Layouts

RowLayout {
    id: rule
    property string section
    spacing: 7

    MaterialText {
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
        MaterialText {
            id: rail
            text: "─".repeat(220)
            color: Theme.line
            font.pixelSize: 11
        }
    }

    MaterialText { text: "┤"; color: Theme.line; font.pixelSize: 11 }
}
