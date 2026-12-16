import QtQuick
import QtQuick.Controls

Slider {
    id: control
    implicitWidth: 150
    implicitHeight: 26
    stepSize: 1
    hoverEnabled: true

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        width: control.availableWidth
        height: 7
        radius: Math.min(height / 2, Theme.cornerRadius)
        color: Theme.wash

        Rectangle {
            width: parent.width * control.visualPosition
            height: parent.height
            radius: Math.min(height / 2, Theme.cornerRadius)
            color: control.enabled ? Theme.accent : Theme.line
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + (control.availableHeight - height) / 2
        implicitWidth: control.pressed || control.hovered ? 17 : 13
        implicitHeight: implicitWidth
        radius: Math.min(width / 2, Theme.cornerRadius)
        color: control.enabled ? Theme.accent : Theme.line
        border.color: control.visualFocus ? Theme.ink : Theme.paper
        border.width: control.visualFocus ? 2 : 1
        Behavior on implicitWidth { NumberAnimation { duration: 100 } }
    }
}
