pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

StackView {
    id: context
    property QsMenuHandle rootMenu: null
    readonly property bool active: rootMenu !== null
    signal actionTriggered()

    visible: active
    implicitHeight: currentItem?.implicitHeight ?? 0
    height: implicitHeight

    function showMenu(handle: QsMenuHandle): void {
        const sameMenu = rootMenu === handle;
        dismiss();
        if (sameMenu || handle === null)
            return;
        rootMenu = handle;
        push(menuPage, {handle}, StackView.Immediate);
    }

    function dismiss(): void {
        clear(StackView.Immediate);
        rootMenu = null;
    }

    function back(): void {
        if (depth > 1)
            pop(StackView.Immediate);
        else
            dismiss();
    }

    Keys.onEscapePressed: back()

    Component {
        id: menuPage

        ColumnLayout {
            id: page
            required property QsMenuHandle handle
            readonly property bool nested: StackView.index > 0
            spacing: 3

            function choose(entry: QsMenuEntry): void {
                if (!entry || !entry.enabled || entry.isSeparator)
                    return;
                if (entry.hasChildren)
                    context.push(menuPage, {handle: entry}, StackView.Immediate);
                else {
                    entry.triggered();
                    context.actionTriggered();
                }
            }

            QsMenuOpener { id: opener; menu: page.handle }

            ConsoleRule { Layout.fillWidth: true; section: "ACTIONS" }

            MaterialButton {
                Layout.fillWidth: true
                visible: page.nested
                text: "‹ Back"
                onClicked: context.back()
            }

            ListView {
                id: entries
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 280)
                clip: true
                focus: true
                model: opener.children
                ScrollBar.vertical: ScrollBar {}

                Keys.onReturnPressed: page.choose(opener.children.values[currentIndex] ?? null)
                Keys.onEnterPressed: page.choose(opener.children.values[currentIndex] ?? null)

                delegate: Item {
                    id: row
                    required property QsMenuEntry modelData
                    readonly property QsMenuEntry entry: modelData
                    width: entries.width
                    height: entry.isSeparator ? 9 : button.implicitHeight

                    Rectangle {
                        visible: row.entry.isSeparator
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 }
                        height: 1
                        color: Theme.line
                    }

                    MaterialButton {
                        id: button
                        anchors.fill: parent
                        visible: !row.entry.isSeparator
                        enabled: row.entry.enabled
                        selected: entries.activeFocus && row.ListView.isCurrentItem
                        text: row.entry.text
                        onClicked: page.choose(row.entry)

                        contentItem: RowLayout {
                            spacing: 7
                            Image {
                                visible: source.toString() !== ""
                                source: row.entry.icon
                                Layout.preferredWidth: 16
                                Layout.preferredHeight: 16
                                fillMode: Image.PreserveAspectFit
                            }
                            MaterialText {
                                visible: text !== ""
                                color: Theme.accent
                                text: {
                                    const checked = row.entry.checkState === Qt.Checked;
                                    switch (row.entry.buttonType) {
                                    case QsMenuButtonType.CheckBox: return checked ? "☑" : "☐";
                                    case QsMenuButtonType.RadioButton: return checked ? "●" : "○";
                                    default: return "";
                                    }
                                }
                            }
                            MaterialText {
                                Layout.fillWidth: true
                                font: button.font
                                text: button.text
                                elide: Text.ElideRight
                                color: button.enabled ? Theme.ink : Theme.muted
                            }
                            MaterialText {
                                visible: row.entry.hasChildren
                                text: "›"
                                color: Theme.accent
                            }
                        }
                    }
                }
            }

            StackView.onActivated: entries.forceActiveFocus()
        }
    }
}
