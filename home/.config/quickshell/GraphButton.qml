import QtQuick
import QtQuick.Controls

Button {
    id: control
    property bool selected: false
    property string hint: ""
    ToolTip.visible: hovered && !!hint
    ToolTip.text: hint
    ToolTip.delay: 450
    padding: 8
    horizontalPadding: 10
    font.family: Theme.family
    font.pixelSize: 16

    contentItem: GraphText {
        text: control.text
        font: control.font
        color: !control.enabled ? Theme.muted : control.selected ? Theme.accent : Theme.ink
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }
    background: Rectangle {
        radius: Theme.cornerRadius
        color: control.down ? Theme.surface : control.hovered || control.selected || control.visualFocus
               ? Theme.wash : "transparent"
        border.width: control.visualFocus || control.selected ? 1 : 0
        border.color: Theme.accent
        Behavior on color { ColorAnimation { duration: 130 } }
    }
    HoverHandler { cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
}
