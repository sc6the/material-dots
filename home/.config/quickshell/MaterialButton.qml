import QtQuick
import QtQuick.Controls

Button {
    id: control
    property bool selected: false
    property real highlightStrength: .22
    property string hint: ""
    ToolTip.visible: hovered && !!hint
    ToolTip.text: hint
    ToolTip.delay: 450
    padding: 8
    horizontalPadding: 10
    font.family: Theme.family
    font.pixelSize: 16

    contentItem: MaterialText {
        text: control.text
        font: control.font
        color: !control.enabled ? Theme.muted : control.selected ? Theme.accent : Theme.ink
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }
    background: Highlight {
        strength: control.highlightStrength
        active: control.hovered || control.selected || control.visualFocus
        pressed: control.down
        focused: control.visualFocus
    }
    HoverHandler { cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
}
