import QtQuick
import qs.Commons as Commons

Column {
    id: root
    property var days: []
    property bool expanded: true
    signal headerFocused(var header)
    property color barColor: Commons.Color.accent
    property color lineColor: Commons.Color.popups.text
    property color muted: Qt.rgba(lineColor.r, lineColor.g, lineColor.b, 0.6)
    property string formatLocale: Commons.I18n.formatLocale
    readonly property int hoveredIndex: {
        if (!hover.hovered || !days.length) return -1
        var left = Commons.Style.space(42), right = chart.width - Commons.Style.space(42)
        return hover.point.position.x >= left && hover.point.position.x < right ? Math.min(days.length - 1, Math.floor((hover.point.position.x - left) / (right - left) * days.length)) : -1
    }
    spacing: Commons.Style.space(8)
    topPadding: Commons.Style.space(22)
    visible: days.length > 0
    property string language: "system"
    property string unit: "mm"
    LocalStrings { id: strings; language: root.language }
    function diagnostics() {
        var origin = chart.mapToGlobal(0, 0)
        return {x: origin.x, y: origin.y, width: chart.width, height: chart.height,
                containsMouse: hover.hovered, mouseX: hover.point.position.x, mouseY: hover.point.position.y,
                index: hoveredIndex, expanded: expanded, sectionHeight: height}
    }
    function valid(value) { return typeof value === "number" && isFinite(value) }
    function number(value, digits) { return valid(value) ? Number(value).toLocaleString(Qt.locale(root.formatLocale), "f", digits || 0) : "—" }
    onDaysChanged: chart.requestPaint()
    onBarColorChanged: chart.requestPaint()
    onLineColorChanged: chart.requestPaint()
    onFormatLocaleChanged: chart.requestPaint()
    onHoveredIndexChanged: chart.requestPaint()
    ChartHeader {
        width: parent.width
        title: strings.t("rain_chart")
        expanded: root.expanded
        onToggleRequested: root.expanded = !root.expanded
        onFocused: header => root.headerFocused(header)
    }
    Column {
        width: parent.width
        spacing: root.spacing
        visible: root.expanded
        onVisibleChanged: if (visible) chart.requestPaint()
    Label { width: parent.width; text: strings.t("rain_legend").arg(root.unit); font.pixelSize: Commons.Style.font.caption; color: root.muted }
    Canvas {
        id: chart
        width: parent.width
        height: Commons.Style.space(250)
        Accessible.role: Accessible.Chart
        Accessible.name: strings.t("rain_chart")
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            if (!root.days.length) return
            var left = Commons.Style.space(42), right = width - Commons.Style.space(42)
            var top = Commons.Style.space(42), bottom = height - Commons.Style.space(30)
            var cell = (right - left) / root.days.length
            var maxValue = 0
            for (var i = 0; i < root.days.length; i++)
                if (root.valid(root.days[i].rain)) maxValue = Math.max(maxValue, root.days[i].rain)
            var ceiling = root.unit === "in" ? Math.max(0.1, Math.ceil(maxValue * 10) / 10) : Math.max(1, Math.ceil(maxValue * 2) / 2)
            function x(index) { return left + (index + 0.5) * cell }
            function amountY(value) { return bottom - value / ceiling * (bottom - top) }
            function chanceY(value) { return bottom - value / 100 * (bottom - top) }
            ctx.font = Commons.Style.font.caption + 'px "' + Commons.Style.font.family + '"'
            ctx.textBaseline = "middle"
            ctx.lineWidth = 1
            ctx.fillStyle = root.muted
            ctx.textAlign = "right"
            ctx.fillText(root.unit, left - Commons.Style.space(7), top - Commons.Style.space(20))
            ctx.textAlign = "left"
            ctx.fillText("%", right + Commons.Style.space(7), top - Commons.Style.space(20))
            for (var tick = 0; tick <= 4; tick++) {
                var y = bottom - tick / 4 * (bottom - top)
                ctx.strokeStyle = Qt.rgba(root.lineColor.r, root.lineColor.g, root.lineColor.b, 0.12)
                ctx.beginPath(); ctx.moveTo(left, y); ctx.lineTo(right, y); ctx.stroke()
                ctx.fillStyle = root.muted
                ctx.textAlign = "right"
                ctx.fillText(root.number(ceiling * tick / 4, root.unit === "in" ? 2 : 1), left - Commons.Style.space(7), y)
                ctx.textAlign = "left"
                ctx.fillText(root.number(25 * tick), right + Commons.Style.space(7), y)
            }
            for (var i = 0; i < root.days.length; i++) {
                var value = root.days[i].rain
                if (!root.valid(value)) continue
                ctx.fillStyle = root.barColor
                ctx.globalAlpha = i === root.hoveredIndex ? 0.95 : 0.55
                ctx.fillRect(x(i) - cell * 0.28, amountY(value), cell * 0.56, Math.max(1, bottom - amountY(value)))
            }
            ctx.globalAlpha = 1
            ctx.strokeStyle = root.lineColor
            ctx.fillStyle = root.lineColor
            ctx.lineWidth = Commons.Style.space(1.5)
            ctx.beginPath()
            var started = false
            for (var i = 0; i < root.days.length; i++) {
                var chance = root.days[i].probability
                if (!root.valid(chance)) { started = false; continue }
                if (started) ctx.lineTo(x(i), chanceY(chance))
                else ctx.moveTo(x(i), chanceY(chance))
                started = true
            }
            ctx.stroke()
            for (var i = 0; i < root.days.length; i++) {
                var day = root.days[i]
                if (root.valid(day.probability)) {
                    ctx.beginPath(); ctx.arc(x(i), chanceY(day.probability), Commons.Style.space(2), 0, Math.PI * 2); ctx.fill()
                }
            }
            // Daily maximum hourly probability and unweighted daily precipitation.
            ctx.font = Math.max(8, Commons.Style.font.caption - 2) + 'px "' + Commons.Style.font.family + '"'
            ctx.textAlign = "center"
            for (var i = 0; i < root.days.length; i++) {
                var day = root.days[i]
                var y = root.valid(day.rain) ? amountY(day.rain) : bottom
                ctx.fillStyle = root.lineColor
                ctx.fillText(root.number(day.probability) + "%", x(i), y - Commons.Style.space(23))
                ctx.fillStyle = root.barColor
                ctx.fillText(root.number(day.rain, root.unit === "in" ? 2 : 1), x(i), y - Commons.Style.space(10))
            }
            ctx.font = Commons.Style.font.caption + 'px "' + Commons.Style.font.family + '"'
            ctx.fillStyle = root.muted
            for (var i = 0; i < root.days.length; i++) {
                if (i % 3 !== 0 && i !== root.days.length - 1) continue
                if (i === root.days.length - 2) continue
                ctx.fillText(Qt.locale(root.formatLocale).toString(new Date(root.days[i].date + "T12:00:00"), "dd.MM."), x(i), bottom + Commons.Style.space(18))
            }
        }
        HoverHandler { id: hover }
        Rectangle {
            visible: root.hoveredIndex >= 0 && root.hoveredIndex < root.days.length
            z: 2
            color: Commons.Color.popups.background
            border.color: root.barColor
            radius: Commons.Style.cornerRadius
            width: hoverLabel.implicitWidth + Commons.Style.space(16)
            height: hoverLabel.implicitHeight + Commons.Style.space(12)
            x: Math.max(0, Math.min(chart.width - width, hover.point.position.x + Commons.Style.space(12)))
            y: Math.max(0, Math.min(chart.height - height, hover.point.position.y - height - Commons.Style.space(10)))
            Label {
                id: hoverLabel
                anchors.centerIn: parent
                font.pixelSize: Commons.Style.font.caption
                text: {
                    if (root.hoveredIndex < 0 || root.hoveredIndex >= root.days.length) return ""
                    var day = root.days[root.hoveredIndex]
                    return Qt.locale(root.formatLocale).toString(new Date(day.date + "T12:00:00"), "ddd dd.MM.") + "\n"
                        + strings.t("rain_hover").arg(root.number(day.rain, root.unit === "in" ? 2 : 1)).arg(root.number(day.probability)).arg(root.unit)
                }
            }
        }
    }
    Label { width: parent.width; text: strings.t("rain_formula"); wrapMode: Text.WordWrap; color: root.muted; font.pixelSize: Commons.Style.font.caption }
    }
}
