import QtQuick
import QtQuick.Controls as Controls
import qs.Commons as Commons

Label {
    id: symbol
    property string description: ""
    property bool hoverActive: pointer.hovered
    Accessible.name: description
    HoverHandler {
        id: pointer
        blocking: false
    }
    Controls.ToolTip {
        visible: symbol.visible && symbol.description !== "" && symbol.hoverActive
        delay: 400
        padding: Commons.Style.space(6)
        background: Rectangle {
            color: Commons.Color.popups.background
            border.color: Commons.Color.popups.border
            radius: Commons.Style.cornerRadius
        }
        contentItem: Label {
            text: symbol.description
            font.pixelSize: Commons.Style.font.caption
            elide: Text.ElideNone
        }
    }
}
