import QtQuick
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Ui as Ui

Column {
    id: root
    property var preferences
    property var translate
    property bool busy: false
    signal change(string key, var value)
    signal reset()
    property int dropIndex: -1
    property string dragging: ""
    property string restoreFocus: ""
    property var order: preferences.sectionOrder
    signal controlFocused(var item)
    spacing: Commons.Style.space(4)
    function reorder(from, to) {
        if (busy || from === to || to < 0 || to >= order.length) return
        var next = order.slice()
        var section = next.splice(from, 1)[0]
        next.splice(to, 0, section)
        restoreFocus = section
        change("sectionOrder", next)
    }
    onOrderChanged: Qt.callLater(function() {
        if (!restoreFocus) return
        var index = order.indexOf(restoreFocus)
        if (index >= 0 && rows.itemAt(index)) rows.itemAt(index).focusHandle()
        restoreFocus = ""
    })
    Label { text: root.translate("sections"); font.bold: true }
    Label { width: parent.width; text: root.translate("sections_hint"); wrapMode: Text.WordWrap; color: Commons.Color.popups.text; opacity: 0.75; font.pixelSize: Commons.Style.font.caption }
    RowLayout {
        width: parent.width
        Label { text: root.translate("section_order"); Layout.fillWidth: true; font.bold: true }
        Label { text: root.translate("section_visible"); Layout.preferredWidth: Commons.Style.space(76); font.bold: true }
        Label { text: root.translate("section_start"); Layout.preferredWidth: Commons.Style.space(115); font.bold: true }
    }
    Column {
        id: list
        width: parent.width
        spacing: root.spacing
        Repeater {
            id: rows
            model: root.order
            Rectangle {
                id: row
                required property string modelData
                required property int index
                function focusHandle() { handle.forceActiveFocus() }
                width: list.width
                height: Commons.Style.space(40)
                radius: Commons.Style.cornerRadius
                color: root.dragging === modelData ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.20) : "transparent"
                border.width: root.dropIndex === index ? 2 : 1
                border.color: root.dropIndex === index ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.15)
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Commons.Style.space(4)
                    spacing: Commons.Style.space(5)
                    Rectangle {
                        id: handle
                        Layout.preferredWidth: Commons.Style.space(32)
                        Layout.fillHeight: true
                        radius: Commons.Style.cornerRadius
                        color: activeFocus || drag.containsMouse ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.15) : "transparent"
                        border.width: activeFocus ? 1 : 0
                        border.color: Commons.Color.accent
                        activeFocusOnTab: true
                        onActiveFocusChanged: if (activeFocus) root.controlFocused(row)
                        Accessible.role: Accessible.Button
                        Accessible.name: root.translate("section_move").arg(root.translate("section_" + row.modelData))
                        Keys.onUpPressed: root.reorder(row.index, row.index - 1)
                        Keys.onDownPressed: root.reorder(row.index, row.index + 1)
                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Home) root.reorder(row.index, 0)
                            else if (event.key === Qt.Key_End) root.reorder(row.index, root.order.length - 1)
                            else return
                            event.accepted = true
                        }
                        Label { anchors.centerIn: parent; text: "⠿"; font.pixelSize: Commons.Style.space(22) }
                        MouseArea {
                            id: drag
                            anchors.fill: parent
                            enabled: !root.busy
                            hoverEnabled: true
                            preventStealing: true
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onPressed: {
                                handle.forceActiveFocus()
                                root.dragging = row.modelData
                                root.dropIndex = row.index
                            }
                            onPositionChanged: if (pressed) {
                                var y = mapToItem(list, mouseX, mouseY).y
                                root.dropIndex = Math.max(0, Math.min(root.order.length - 1,
                                    Math.floor(y / (row.height + list.spacing))))
                            }
                            onReleased: {
                                var target = root.dropIndex
                                root.dragging = ""
                                root.dropIndex = -1
                                if (target >= 0) root.reorder(row.index, target)
                            }
                            onCanceled: { root.dragging = ""; root.dropIndex = -1 }
                        }
                    }
                    Label { text: root.translate("section_" + row.modelData); Layout.fillWidth: true; Layout.minimumWidth: 0 }
                    Ui.ToggleSwitch {
                        id: toggle
                        Layout.preferredWidth: Commons.Style.space(66)
                        foreground: Commons.Color.popups.text
                        checked: root.preferences[row.modelData + "Visible"]
                        busy: root.busy
                        activeFocusOnTab: true
                        hasCursor: activeFocus
                        onActiveFocusChanged: if (activeFocus) root.controlFocused(row)
                        Accessible.role: Accessible.CheckBox
                        Accessible.name: root.translate("section_" + row.modelData)
                        Accessible.checked: checked
                        Accessible.onPressAction: if (!busy) toggled()
                        Keys.onSpacePressed: if (!busy) toggled()
                        Keys.onReturnPressed: if (!busy) toggled()
                        onToggled: root.change(row.modelData + "Visible", !checked)
                    }
                    Ui.Dropdown {
                        Layout.preferredWidth: Commons.Style.space(115)
                        showLabel: false
                        onActiveFocusChanged: if (activeFocus) root.controlFocused(row)
                        enabled: !root.busy && toggle.checked
                        foreground: Commons.Color.popups.text
                        options: [{value:"true",label:root.translate("expanded")}, {value:"false",label:root.translate("collapsed")}]
                        value: String(root.preferences[row.modelData + "Expanded"])
                        onChanged: function(v) {
                            root.change(row.modelData + "Expanded", v === "true")
                            value = Qt.binding(function(){return String(root.preferences[row.modelData + "Expanded"])})
                        }
                    }
                }
            }
        }
    }
    Ui.Button {
        text: root.translate("section_reset")
        focusable: true
        onActiveFocusChanged: if (activeFocus) root.controlFocused(this)
        enabled: !root.busy
        onClicked: root.reset()
    }
    Label { width: parent.width; text: root.translate("marine_coastal"); wrapMode: Text.WordWrap; font.pixelSize: Commons.Style.font.caption; opacity: 0.75 }
}
