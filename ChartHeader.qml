import QtQuick
import QtQuick.Layouts
import qs.Commons as Commons

Rectangle {
    id: root
    property string title: ""
    property string firstLabel: ""
    property string secondLabel: ""
    property color firstColor: Commons.Color.accent
    property color secondColor: Commons.Color.popups.text
    property bool expanded: true
    signal toggleRequested()
    signal focused(var header)
    height: Commons.Style.space(32)
    radius: Commons.Style.cornerRadius
    color: hover.containsMouse || activeFocus ? Qt.rgba(secondColor.r, secondColor.g, secondColor.b, 0.07) : "transparent"
    border.width: activeFocus ? 1 : 0
    border.color: firstColor
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.expandable: true
    Accessible.expanded: expanded
    Accessible.onPressAction: toggleRequested()
    onActiveFocusChanged: if (activeFocus) focused(root)
    Keys.onReturnPressed: toggleRequested()
    Keys.onEnterPressed: toggleRequested()
    Keys.onSpacePressed: toggleRequested()
    RowLayout {
        anchors.fill: parent
        spacing: Commons.Style.space(8)
        Label { text: root.expanded ? "⌄" : "›"; color: root.firstColor }
        Label { text: root.title; font.bold: true; Layout.fillWidth: true }
        Label { visible: root.firstLabel !== ""; text: "━ " + root.firstLabel; color: root.firstColor; font.pixelSize: Commons.Style.font.caption }
        Label { visible: root.secondLabel !== ""; text: "━ " + root.secondLabel; color: root.secondColor; opacity: 0.7; font.pixelSize: Commons.Style.font.caption }
    }
    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { root.forceActiveFocus(); root.toggleRequested() }
    }
}
