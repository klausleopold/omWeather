import QtQuick
import QtQuick.Layouts
import qs.Commons as Commons

Column {
    id: root
    property var days: []
    property bool expanded: true
    property bool decorations: true
    property int valueDecimals: 0
    property int tickDecimals: 0
    property real boundPadding: 1
    property bool marineDetails: false
    property string periodLabel: ""
    property string directionLabel: ""
    property string powerLabel: ""
    property string directionDescription: ""
    property string periodDescription: ""
    property string powerDescription: ""
    readonly property real plotLeft: Commons.Style.space(marineDetails ? 88 : 42)
    property string upperField: "max"
    property string lowerField: "min"
    property string valueSuffix: "°C"
    property string tickSuffix: "°"
    property real tickStep: 5
    property bool zeroBaseline: false
    property string caption: ""
    signal headerFocused(var header)
    property string title: ""
    property string maximumLabel: ""
    property string minimumLabel: ""
    property var weatherIcon: function(code) { return "" }
    property var weatherDescription: function(code) { return "" }
    property string sunshineLabel: ""
    property color sunYellow: "#f6ca4d"
    property color sunGrey: "#707070"
    function dayX(index, availableWidth) {
        return plotLeft + index * (availableWidth - plotLeft - Commons.Style.space(24)) / Math.max(1, days.length - 1)
    }
    function sunColor(fraction) {
        if (typeof fraction !== "number" || !isFinite(fraction)) return "transparent"
        var f = Math.max(0, Math.min(1, fraction))
        return Qt.rgba(sunGrey.r + (sunYellow.r - sunGrey.r) * f,
                       sunGrey.g + (sunYellow.g - sunGrey.g) * f,
                       sunGrey.b + (sunYellow.b - sunGrey.b) * f, 1)
    }
    property color maximumColor: Commons.Color.accent
    property color minimumColor: Commons.Color.popups.text
    property color muted: Qt.rgba(minimumColor.r, minimumColor.g, minimumColor.b, 0.55)
    property string formatLocale: Commons.I18n.formatLocale
    readonly property var hoveredPoint: hover.hovered ? pointAt(hover.point.position.x, hover.point.position.y) : null
    function diagnostics() {
        var origin = chart.mapToGlobal(0, 0)
        var sunOrigin = sunStrip.mapToGlobal(0, 0)
        return {x: origin.x, y: origin.y, width: chart.width, height: chart.height,
                containsMouse: hover.hovered, mouseX: hover.point.position.x, mouseY: hover.point.position.y,
                bounds: chartBounds(), point: hoveredPoint, expanded: expanded, sectionHeight: height,
                sunshine: {x: sunOrigin.x, y: sunOrigin.y, width: sunStrip.width, height: sunStrip.height, index: sunStrip.hoveredIndex}}
    }
    function chartBounds() {
        var values = []
        for (var i = 0; i < days.length; i++) {
            if (typeof days[i][root.lowerField] === "number" && isFinite(days[i][root.lowerField])) values.push(days[i][root.lowerField])
            if (typeof days[i][root.upperField] === "number" && isFinite(days[i][root.upperField])) values.push(days[i][root.upperField])
        }
        if (!values.length) return null
        return {low: zeroBaseline ? 0 : Math.floor((Math.min.apply(null, values) - boundPadding) / tickStep) * tickStep,
                high: Math.ceil((Math.max.apply(null, values) + boundPadding) / tickStep) * tickStep}
    }
    function pointAt(px, py) {
        var bounds = chartBounds()
        if (!bounds) return null
        var best = null
        var distance = Math.pow(Commons.Style.space(14), 2)
        var left = root.plotLeft, right = chart.width - Commons.Style.space(24)
        var top = Commons.Style.space(22), bottom = chart.height - Commons.Style.space(42)
        for (var i = 0; i < days.length; i++) {
            var x = left + i * (right - left) / Math.max(1, days.length - 1)
            for (var k = 0; k < 2; k++) {
                var key = k === 0 ? root.upperField : root.lowerField
                var value = days[i][key]
                if (typeof value !== "number" || !isFinite(value)) continue
                var y = bottom - (value - bounds.low) * (bottom - top) / (bounds.high - bounds.low)
                var d = Math.pow(px - x, 2) + Math.pow(py - y, 2)
                if (d <= distance) {
                    distance = d
                    best = {date: days[i].date, value: value, label: k === 0 ? maximumLabel : minimumLabel}
                }
            }
        }
        return best
    }
    spacing: Commons.Style.space(10)
    visible: days.length > 0
    topPadding: Commons.Style.space(20)

    onDaysChanged: chart.requestPaint()
    onMaximumColorChanged: chart.requestPaint()
    onMinimumColorChanged: chart.requestPaint()
    onFormatLocaleChanged: chart.requestPaint()

    ChartHeader {
        width: parent.width
        title: root.title
        firstLabel: root.maximumLabel
        secondLabel: root.minimumLabel
        firstColor: root.maximumColor
        secondColor: root.minimumColor
        expanded: root.expanded
        onToggleRequested: root.expanded = !root.expanded
        onFocused: header => root.headerFocused(header)
    }
    Column {
        width: parent.width
        spacing: root.spacing
        visible: root.expanded
        onVisibleChanged: if (visible) chart.requestPaint()
        Item {
        width: parent.width
        height: Commons.Style.space(24)
        visible: root.decorations
        Repeater {
            model: root.days
            WeatherSymbol {
                required property var modelData
                required property int index
                width: Commons.Style.space(30)
                x: root.dayX(index, parent.width) - width / 2
                text: root.weatherIcon(modelData.code)
                description: root.weatherDescription(modelData.code)
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Commons.Style.space(21)
            }
        }
    }
    Canvas {
        id: chart
        width: parent.width
        height: Commons.Style.space(210)
        Accessible.role: Accessible.Chart
        Accessible.name: root.title + " · " + root.maximumLabel + " / " + root.minimumLabel
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        HoverHandler { id: hover }
        Rectangle {
            visible: root.hoveredPoint !== null
            z: 2
            color: Commons.Color.popups.background
            border.color: Commons.Color.accent
            radius: Commons.Style.cornerRadius
            width: hoverLabel.implicitWidth + Commons.Style.space(16)
            height: hoverLabel.implicitHeight + Commons.Style.space(12)
            x: Math.max(0, Math.min(chart.width - width, hover.point.position.x + Commons.Style.space(12)))
            y: Math.max(0, hover.point.position.y - height - Commons.Style.space(10))
            Label {
                id: hoverLabel
                anchors.centerIn: parent
                font.pixelSize: Commons.Style.font.caption
                text: root.hoveredPoint ? Qt.locale(root.formatLocale).toString(new Date(root.hoveredPoint.date + "T12:00:00"), "ddd dd.MM.") : ""
            }
        }
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var days = root.days
            var bounds = root.chartBounds()
            if (!bounds) return
            var low = bounds.low, high = bounds.high
            var left = root.plotLeft
            var right = width - Commons.Style.space(24)
            var top = Commons.Style.space(22)
            var bottom = height - Commons.Style.space(42)
            function x(index) { return left + index * (right - left) / Math.max(1, days.length - 1) }
            function y(value) { return bottom - (value - low) * (bottom - top) / (high - low) }
            ctx.font = Commons.Style.font.caption + 'px "' + Commons.Style.font.family + '"'
            ctx.textBaseline = "middle"
            ctx.lineWidth = 1
            for (var tick = low; tick <= high; tick += root.tickStep) {
                ctx.strokeStyle = Qt.rgba(root.minimumColor.r, root.minimumColor.g, root.minimumColor.b, tick === 0 ? 0.25 : 0.1)
                ctx.beginPath()
                ctx.moveTo(left, y(tick))
                ctx.lineTo(right, y(tick))
                ctx.stroke()
                ctx.fillStyle = root.muted
                ctx.textAlign = "right"
                ctx.fillText(Number(tick).toLocaleString(Qt.locale(root.formatLocale), "f", root.tickDecimals) + root.tickSuffix, left - Commons.Style.space(8), y(tick))
            }
            function curve(field, color, alpha) {
                ctx.strokeStyle = color
                ctx.fillStyle = color
                ctx.globalAlpha = alpha
                ctx.lineWidth = Commons.Style.space(2)
                ctx.lineJoin = "round"
                ctx.lineCap = "round"
                ctx.beginPath()
                var started = false
                for (var j = 0; j < days.length; j++) {
                    var value = days[j][field]
                    if (typeof value !== "number" || !isFinite(value)) { started = false; continue }
                    if (!started) ctx.moveTo(x(j), y(value))
                    else ctx.lineTo(x(j), y(value))
                    started = true
                }
                ctx.stroke()
                for (var j = 0; j < days.length; j++) {
                    var value = days[j][field]
                    if (typeof value !== "number" || !isFinite(value)) continue
                    ctx.beginPath()
                    ctx.arc(x(j), y(value), Commons.Style.space(2.5), 0, Math.PI * 2)
                    ctx.fill()
                }
                ctx.globalAlpha = 1
            }
            curve(root.upperField, root.maximumColor, 1)
            curve(root.lowerField, root.minimumColor, 0.7)
            // Direct labels stay above maxima and below minima.
            ctx.textAlign = "center"
            ctx.font = Math.max(8, Commons.Style.font.caption - 1) + 'px "' + Commons.Style.font.family + '"'
            for (var i = 0; i < days.length; i++) {
                for (var k = 0; k < 2; k++) {
                    var field = k === 0 ? root.upperField : root.lowerField
                    var value = days[i][field]
                    if (typeof value !== "number" || !isFinite(value)) continue
                    ctx.fillStyle = k === 0 ? root.maximumColor : root.minimumColor
                    ctx.globalAlpha = k === 0 ? 1 : 0.8
                    ctx.fillText(Number(value).toLocaleString(Qt.locale(root.formatLocale), "f", root.valueDecimals) + root.valueSuffix, x(i), y(value) + (k === 0 ? -1 : 1) * Commons.Style.space(13))
                }
            }
            ctx.globalAlpha = 1
            ctx.font = Commons.Style.font.caption + 'px "' + Commons.Style.font.family + '"'
            ctx.fillStyle = root.muted
            ctx.textAlign = "center"
            for (var i = 0; i < days.length; i++) {
                if (i % 3 !== 0 && i !== days.length - 1) continue
                if (i === days.length - 2) continue
                var date = new Date(days[i].date + "T12:00:00")
                ctx.fillText(Qt.locale(root.formatLocale).toString(date, "dd.MM."), x(i), bottom + Commons.Style.space(31))
            }
        }
    }
    Item {
        width: parent.width
        height: Commons.Style.space(66)
        visible: root.marineDetails
        Column {
            spacing: Commons.Style.space(4)
            Repeater {
                model: [
                    {label: root.directionLabel, description: root.directionDescription},
                    {label: root.periodLabel, description: root.periodDescription},
                    {label: root.powerLabel, description: root.powerDescription}
                ]
                WeatherSymbol {
                    required property var modelData
                    width: root.plotLeft - Commons.Style.space(20)
                    height: Commons.Style.space(18)
                    font.pixelSize: Commons.Style.font.caption
                    text: modelData.label
                    description: modelData.description
                }
            }
        }
        Repeater {
            model: root.days
            Column {
                required property var modelData
                required property int index
                width: (parent.width - root.plotLeft - Commons.Style.space(24)) / Math.max(1, root.days.length - 1)
                x: root.dayX(index, parent.width) - width / 2
                spacing: Commons.Style.space(4)
                Label { width: parent.width; height: Commons.Style.space(18); horizontalAlignment: Text.AlignHCenter; font.pixelSize: Commons.Style.font.caption; text: typeof modelData.direction === "number" ? ["↑","↗","→","↘","↓","↙","←","↖"][Math.round(modelData.direction / 45) % 8] : "—" }
                Label { width: parent.width; height: Commons.Style.space(18); horizontalAlignment: Text.AlignHCenter; font.pixelSize: Commons.Style.font.caption; text: typeof modelData.period === "number" ? Number(modelData.period).toLocaleString(Qt.locale(root.formatLocale), "f", 0) : "—" }
                Label { width: parent.width; height: Commons.Style.space(18); horizontalAlignment: Text.AlignHCenter; font.pixelSize: Commons.Style.font.caption; text: typeof modelData.power === "number" && isFinite(modelData.power) ? Number(modelData.power).toLocaleString(Qt.locale(root.formatLocale), "f", modelData.power >= 10 ? 0 : 1) : "—" }
            }
        }
    }
    Item {
        id: sunStrip
        visible: root.decorations
        width: parent.width
        height: Commons.Style.space(34)
        z: 3
        readonly property int hoveredIndex: {
            if (!sunHover.hovered || !root.days.length) return -1
            var step = (width - Commons.Style.space(66)) / Math.max(1, root.days.length - 1)
            var index = Math.round((sunHover.point.position.x - Commons.Style.space(42)) / step)
            return index >= 0 && index < root.days.length ? index : -1
        }
        Repeater {
            model: root.days
            Item {
                required property var modelData
                required property int index
                width: Math.min(Commons.Style.space(38), (parent.width - Commons.Style.space(66)) / Math.max(1, root.days.length - 1) - Commons.Style.space(3))
                height: parent.height
                x: root.dayX(index, parent.width) - width / 2
                Rectangle {
                    width: parent.width
                    height: Commons.Style.space(7)
                    radius: Commons.Style.space(2)
                    color: root.sunColor(modelData.sunshineFraction)
                    border.width: modelData.sunshineFraction === null || modelData.sunshineFraction === undefined ? 1 : 0
                    border.color: root.muted
                }
                Label {
                    y: Commons.Style.space(12)
                    width: parent.width + Commons.Style.space(6)
                    anchors.horizontalCenter: parent.horizontalCenter
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: Math.max(8, Commons.Style.font.caption - 1)
                    text: typeof modelData.sunshineHours === "number" ? Number(modelData.sunshineHours).toLocaleString(Qt.locale(root.formatLocale), "f", 1) + "h" : "—"
                }
            }
        }
        HoverHandler {
            id: sunHover
        }
        Rectangle {
            visible: sunStrip.hoveredIndex >= 0
            z: 2
            color: Commons.Color.popups.background
            border.color: Commons.Color.accent
            radius: Commons.Style.cornerRadius
            width: sunDate.implicitWidth + Commons.Style.space(16)
            height: sunDate.implicitHeight + Commons.Style.space(12)
            x: Math.max(0, Math.min(sunStrip.width - width, sunHover.point.position.x + Commons.Style.space(12)))
            y: -height - Commons.Style.space(8)
            Label {
                id: sunDate
                anchors.centerIn: parent
                font.pixelSize: Commons.Style.font.caption
                text: sunStrip.hoveredIndex >= 0 ? Qt.locale(root.formatLocale).toString(new Date(root.days[sunStrip.hoveredIndex].date + "T12:00:00"), "ddd dd.MM.") : ""
            }
        }
    }
    Label { visible: root.decorations; width: parent.width; text: root.sunshineLabel; color: root.muted; font.pixelSize: Commons.Style.font.caption; wrapMode: Text.WordWrap }
    Label { visible: root.caption !== ""; width: parent.width; text: root.caption; color: root.muted; font.pixelSize: Commons.Style.font.caption; wrapMode: Text.WordWrap }
    }
}
