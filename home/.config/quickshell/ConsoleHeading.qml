import QtQuick
import QtQuick.Layouts

RowLayout {
    id: heading
    property string title
    property string mood
    spacing: 10

    GraphText {
        Layout.fillWidth: true
        text: "┌─ " + heading.title
        color: Theme.accent
        font.bold: true
        elide: Text.ElideRight
    }

    GraphText {
        visible: !!heading.mood
        text: heading.mood
        color: Theme.muted
    }
}
