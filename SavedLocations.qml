import QtQuick
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Ui as Ui

ColumnLayout {
    id: root
    required property var locations
    required property string currentValue
    required property bool busy
    required property var translate
    property bool expanded: false
    property string pendingValue: ""
    signal removeRequested(string value)
    signal controlFocused(Item item)

    onVisibleChanged: if (!visible) expanded = false
    onExpandedChanged: pendingValue = ""
    onLocationsChanged: pendingValue = ""
    onCurrentValueChanged: pendingValue = ""

    component Action: Ui.Button {
        focusable: true
        foreground: Commons.Color.popups.text
        onActiveFocusChanged: if (activeFocus) root.controlFocused(this)
    }

    Action {
        id: header
        Layout.fillWidth: true
        leftAlign: true
        text: (root.expanded ? "▾ " : "▸ ") + root.translate("saved_locations") + " (" + root.locations.length + ")"
        onClicked: root.expanded = !root.expanded
    }
    Repeater {
        model: root.expanded ? root.locations : []
        RowLayout {
            id: row
            required property var modelData
            readonly property bool current: modelData.value === root.currentValue
            readonly property bool confirming: modelData.value === root.pendingValue
            Layout.fillWidth: true
            function cancel() {
                root.pendingValue = ""
                removeButton.forceActiveFocus()
            }
            Keys.onEscapePressed: event => {
                event.accepted = confirming
                if (confirming) cancel()
            }
            Label {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: row.modelData.name
                wrapMode: Text.Wrap
                elide: Text.ElideNone
            }
            Label {
                visible: row.current
                text: root.translate("location_active")
                font.pixelSize: Commons.Style.font.caption
            }
            Action {
                id: removeButton
                visible: !row.current && !row.confirming
                enabled: !root.busy
                text: root.translate("remove")
                onClicked: {
                    root.pendingValue = row.modelData.value
                    cancelButton.forceActiveFocus()
                }
            }
            Action {
                id: cancelButton
                visible: row.confirming
                text: root.translate("cancel")
                onClicked: row.cancel()
            }
            Action {
                visible: row.confirming
                enabled: !root.busy
                text: root.translate("confirm_remove")
                onClicked: {
                    root.pendingValue = ""
                    header.forceActiveFocus()
                    root.removeRequested(row.modelData.value)
                }
            }
        }
    }
}
