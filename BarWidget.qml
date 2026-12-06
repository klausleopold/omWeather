import QtQuick
import "Display.js" as Display
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui as Ui

Ui.BarWidget {
    id: root
    moduleName: "klausleopold.omweather"
    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    property bool opened: false
    property bool popoutSwitchClosing: false
    property bool settingsOpen: false
    property bool autoRefresh: true
    property var report: null
    property date clockNow: new Date()
    property var results: []
    property var locations: []
    property string selectedLocation: ""
    property var pending: ({action: "fetch"})
    property string errorKey: ""
    readonly property var current: report ? report.current : null
    readonly property string backend: decodeURIComponent(Qt.resolvedUrl("backend.py").toString().replace(/^file:\/\//, ""))
    readonly property color foreground: Commons.Color.popups.text
    readonly property color muted: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.58)
    property var display: ({language:"system", temperatureUnit:"C", windUnit:"km/h", rainUnit:"mm", pressureUnit:"hPa", refreshMinutes:15, clockFormat:"system", temperatureExpanded:true, windExpanded:true, rainExpanded:true})
    readonly property var chartDays: Display.days(report ? report.days : [], display)
    LocalStrings { id: strings; language: root.display.language }
    function setting(key, value) {
        var change = {}; change[key] = value
        run({action:"preferences", display:change})
    }
    function preset(imperial) {
        run({action:"preferences", display:{temperatureUnit:imperial?"F":"C", windUnit:imperial?"mph":"km/h", rainUnit:imperial?"in":"mm", pressureUnit:imperial?"inHg":"hPa"}})
    }
    function rounded(value, unit, digits) { return number(Display.convert(value, unit), digits) }
    function amount(value) { return rounded(value, display.rainUnit, display.rainUnit === "in" ? 2 : 1) + " " + display.rainUnit }
    function timeLabel(value) {
        if (!value || (display.clockFormat !== "12" && !(display.clockFormat === "system" && /AP|ap/.test(Qt.locale(strings.formatLocale).timeFormat(Locale.ShortFormat))))) return value
        var hour = Number(value.slice(0,2))
        return (hour % 12 || 12) + value.slice(2) + (hour < 12 ? " AM" : " PM")
    }

    function number(value, decimals) {
        if (typeof value !== "number" || !isFinite(value)) return "—"
        var digits = decimals || 0
        var scale = Math.pow(10, digits)
        return (Math.round(value * scale) / scale || 0).toLocaleString(Qt.locale(strings.formatLocale), "f", digits)
    }
    function temp(value) { return value === null || value === undefined ? "—" : rounded(value, display.temperatureUnit, 0) + "°" + display.temperatureUnit }
    function category(code) { return Display.weatherCategory(code) }
    function weatherDescription(code, night) { return strings.t(Display.weatherDescriptionKey(code, night)) }
    function icon(code, night) {
        var key = category(code)
        return ({clear: night ? "" : "", partly: night ? "" : "", cloudy: "", fog: "", drizzle: "", rain: "", snow: "", showers: "", storm: "", unknown: "—"})[key]
    }
    function dayLabel(date, index) {
        var d = new Date(date + "T12:00:00")
        var locale = Qt.locale(strings.formatLocale)
        return (index === 0 ? strings.t("today") : index === 1 ? strings.t("tomorrow") : locale.toString(d, "dddd")) + " · " + locale.toString(d, "dd.MM.")
    }
    function forecastHours(day) {
        var updated = root.report && root.report.updated
        if (!updated) return day.hours
        var offset = /([+-])(\d\d):(\d\d)$/.exec(updated)
        var minutes = offset ? (offset[1] === "-" ? -1 : 1) * (Number(offset[2])*60 + Number(offset[3])) : 0
        var local = new Date(clockNow.getTime() + minutes * 60000)
        var today = local.toISOString().slice(0,10)
        if (day.date !== today) return day.hours
        var hour = local.getUTCHours()
        return day.hours.filter(function(entry) { return parseInt(entry.time.slice(0, 2), 10) >= hour })
    }
    function run(request) {
        if (worker.running) return
        errorKey = ""
        pending = request
        worker.running = true
    }
    function open() {
        clockNow = new Date()
        opened = true
        if (!report) run({action: "fetch"})
    }
    function close() { locationPicker.close(); opened = false; settingsOpen = false }
    function closeForPopoutSwitch() {
        popoutSwitchClosing = true
        close()
        Qt.callLater(function() { root.popoutSwitchClosing = false })
    }
    function revealHeader(header) {
        var view = scroll.contentItem
        var y = header.mapToItem(forecastColumn, 0, 0).y
        var target = view.contentY
        if (y < target) target = y
        else if (y + header.height > target + view.height) target = y + header.height - view.height
        view.contentY = Math.max(0, Math.min(target, Math.max(0, view.contentHeight - view.height)))
    }
    function toggle() { opened ? close() : open() }
    IpcHandler {
        target: "klausleopold.omweather"
        function locations(): void {
            root.open()
            Qt.callLater(function() { locationPicker.open() })
        }
        function temperature(): void {
            root.open()
            Qt.callLater(function() {
                var view = scroll.contentItem
                view.contentY = Math.min(temperatureChart.y, Math.max(0, view.contentHeight - view.height))
            })
        }
        function wind(): void {
            root.open()
            Qt.callLater(function() {
                var view = scroll.contentItem
                view.contentY = Math.min(windChart.y, Math.max(0, view.contentHeight - view.height))
            })
        }
        function windInfo(): string { return JSON.stringify(windChart.diagnostics()) }
        function precipitation(): void {
            root.open()
            Qt.callLater(function() {
                var view = scroll.contentItem
                view.contentY = Math.min(rainChart.y, Math.max(0, view.contentHeight - view.height))
            })
        }
        function chartInfo(): string { return JSON.stringify(temperatureChart.diagnostics()) }
        function rainInfo(): string { return JSON.stringify(rainChart.diagnostics()) }
    }
    Component.onCompleted: run({action: "fetch"})
    Timer {
        interval: 60000
        repeat: true
        running: root.opened
        onTriggered: root.clockNow = new Date()
    }
    Timer {
        interval: root.display.refreshMinutes * 60000
        repeat: true
        running: root.autoRefresh
        onTriggered: root.run({action: "fetch"})
    }
    Process {
        id: worker
        command: ["python3", "-B", root.backend]
        stdinEnabled: true
        onStarted: write(JSON.stringify(root.pending) + "\n")
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (text.length > 200000) throw new Error("limit")
                    var reply = JSON.parse(text)
                    if (!reply.ok) { root.errorKey = reply.error || "network_error"; return }
                    if (reply.report) root.report = reply.report
                    else if (root.pending.action === "location" || root.pending.action === "fetch") root.report = null
                    if (reply.results) root.results = reply.results
                    if (reply.preferences) {
                        var previous = root.display
                        root.display = reply.preferences
                        if (previous.temperatureExpanded !== root.display.temperatureExpanded) temperatureChart.expanded = root.display.temperatureExpanded
                        if (previous.windExpanded !== root.display.windExpanded) windChart.expanded = root.display.windExpanded
                        if (previous.rainExpanded !== root.display.rainExpanded) rainChart.expanded = root.display.rainExpanded
                        root.autoRefresh = reply.preferences.autoRefresh
                        root.locations = reply.preferences.locations || []
                        root.selectedLocation = reply.preferences.selectedLocation || ""
                    }
                    if (reply.error) root.errorKey = reply.error
                    if (root.pending.action === "location") { root.settingsOpen = false; root.results = [] }
                } catch (e) { root.errorKey = "network_error" }
            }
        }
    }
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/settings/weather.json"
        watchChanges: true
        printErrors: false
        onFileChanged: { reload(); root.report = null; locationDelay.restart() }
    }
    Timer { id: locationDelay; interval: 1000; onTriggered: { if (worker.running) restart(); else root.run({action: "fetch"}) } }
    Ui.WidgetButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: root.current ? root.icon(root.current.weather_code, root.current.is_day === 0) + "  " + root.temp(root.current.temperature_2m) : "—  —"
        active: root.opened
        tooltipText: root.current ? root.weatherDescription(root.current.weather_code, root.current.is_day === 0) : strings.t("unknown")
        onPressed: function(b) { if (b === Qt.MiddleButton) root.run({action: "fetch", force: true}); else root.toggle() }
    }
    Ui.KeyboardPanel {
        id: popup
        anchorItem: button
        owner: root
        bar: root.bar
        open: root.opened
        focusTarget: body
        contentWidth: fittedContentWidth(Commons.Style.space(620))
        contentHeight: cappedContentHeight(Commons.Style.space(790))
        ColumnLayout {
            id: body
            anchors.fill: parent
            spacing: Commons.Style.space(10)
            focus: true
            Keys.onEscapePressed: root.close()
            Keys.onPressed: function(event) {
                if (root.settingsOpen || locationPicker.popupOpen) return
                var view = scroll.contentItem
                var maxY = Math.max(0, view.contentHeight - view.height)
                if (event.key === Qt.Key_PageDown) view.contentY = Math.min(maxY, view.contentY + view.height * 0.8)
                else if (event.key === Qt.Key_PageUp) view.contentY = Math.max(0, view.contentY - view.height * 0.8)
                else if (event.key === Qt.Key_End) view.contentY = maxY
                else if (event.key === Qt.Key_Home) view.contentY = 0
                else return
                event.accepted = true
            }
            RowLayout {
                Layout.fillWidth: true
                Ui.Dropdown {
                    id: locationPicker
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    showLabel: false
                    value: root.selectedLocation
                    options: root.locations.map(function(place) { return {value: place.value, label: place.name} })
                    enabled: !worker.running && root.locations.length > 0
                    foreground: root.foreground
                    onChanged: function(value) {
                        if (value === root.selectedLocation) return
                        var place = root.locations.find(function(item) { return item.value === value })
                        if (place) root.run({action: "location", name: place.name, latitude: place.latitude, longitude: place.longitude})
                        locationPicker.value = Qt.binding(function() { return root.selectedLocation })
                    }
                }
                Label { text: worker.running ? strings.t("loading") : ""; color: root.muted; font.pixelSize: Commons.Style.font.caption }
                Ui.Button { text: "⚙"; focusable: true; foreground: root.foreground; tooltipText: strings.t("settings"); onClicked: root.settingsOpen = !root.settingsOpen }
            }
            ColumnLayout {
                visible: root.settingsOpen
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    Ui.TextField { id: city; Layout.fillWidth: true; placeholderText: strings.t("city"); onAccepted: root.run({action: "search", query: text, language: strings.effectiveLanguage}) }
                    Ui.Button { text: strings.t("search"); focusable: true; foreground: root.foreground; enabled: !worker.running; onClicked: root.run({action: "search", query: city.text, language: strings.effectiveLanguage}) }
                }
                Repeater {
                    model: root.results
                    Ui.Button {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.name + " · " + modelData.region
                        foreground: root.foreground
                        leftAlign: true
                        focusable: true
                        enabled: !worker.running
                        onClicked: root.run({action: "location", name: modelData.name + (modelData.region ? " · " + modelData.region : ""), latitude: modelData.latitude, longitude: modelData.longitude})
                    }
                }
                RowLayout {
                    Ui.Button { text: strings.t(root.autoRefresh ? "auto_on" : "auto_off").arg(root.display.refreshMinutes); foreground: root.foreground; focusable: true; enabled: !worker.running; onClicked: root.run({action: "preferences", autoRefresh: !root.autoRefresh}) }
                    Ui.Button { text: strings.t("refresh"); foreground: root.foreground; focusable: true; enabled: !worker.running; onClicked: root.run({action: "fetch", force: true}) }
                }
                RowLayout {
                    Ui.Button { text: strings.t("metric"); focusable: true; enabled: !worker.running; onClicked: root.preset(false) }
                    Ui.Button { text: strings.t("imperial"); focusable: true; enabled: !worker.running; onClicked: root.preset(true) }
                }
                GridLayout {
                    columns: 2
                    Layout.fillWidth: true
                    Repeater {
                        model: [
                            {key:"language", values:["system","en","de"], labels:[strings.t("system"),"English","Deutsch"]},
                            {key:"temperatureUnit", values:["C","F"], labels:["°C","°F"]},
                            {key:"windUnit", values:["km/h","m/s","mph","kn"]},
                            {key:"rainUnit", values:["mm","in"]},
                            {key:"pressureUnit", values:["hPa","inHg","mmHg"]},
                            {key:"clockFormat", values:["system","12","24"], labels:[strings.t("system"),"12 h","24 h"]},
                            {key:"refreshMinutes", values:[15,30,60]},
                            {key:"temperatureExpanded", values:[true,false], labels:[strings.t("expanded"),strings.t("collapsed")]},
                            {key:"windExpanded", values:[true,false], labels:[strings.t("expanded"),strings.t("collapsed")]},
                            {key:"rainExpanded", values:[true,false], labels:[strings.t("expanded"),strings.t("collapsed")]}
                        ]
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Label {
                                id: settingLabel
                                text: strings.t(modelData.key)
                                Layout.fillWidth: true
                                HoverHandler { id: settingHover }
                                Controls.ToolTip {
                                    visible: settingLabel.truncated && settingHover.hovered
                                    delay: 400
                                    padding: Commons.Style.space(6)
                                    background: Rectangle {
                                        color: Commons.Color.popups.background
                                        border.color: Commons.Color.popups.border
                                        radius: Commons.Style.cornerRadius
                                    }
                                    contentItem: Label {
                                        text: settingLabel.text
                                        font.pixelSize: Commons.Style.font.caption
                                        elide: Text.ElideNone
                                    }
                                }
                            }
                            Ui.Dropdown {
                                showLabel: false
                                enabled: !worker.running
                                options: modelData.values.map(function(v,i){return {value:String(v),label:modelData.labels ? modelData.labels[i] : String(v)}})
                                value: String(root.display[modelData.key])
                                onChanged: function(v) {
                                    var selected = modelData.values.find(function(x){return String(x) === v})
                                    root.setting(modelData.key, selected)
                                    value = Qt.binding(function(){return String(root.display[modelData.key])})
                                }
                            }
                        }
                    }
                }
                Label { text: strings.t("about"); Layout.fillWidth: true; wrapMode: Text.WordWrap; color: root.muted }
                Label { text: strings.t("data_credits"); Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: Commons.Style.font.caption; color: root.muted }
                Label { text: strings.t("privacy"); Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: Commons.Style.font.caption; color: root.muted }
            }
            RowLayout {
                visible: !!root.current
                Layout.fillWidth: true
                spacing: Commons.Style.space(18)
                WeatherSymbol {
                    text: root.current ? root.icon(root.current.weather_code, root.current.is_day === 0) : ""
                    description: root.current ? root.weatherDescription(root.current.weather_code, root.current.is_day === 0) : ""
                    font.pixelSize: Commons.Style.space(48)
                }
                ColumnLayout {
                    Label { text: root.current ? root.temp(root.current.temperature_2m) : "—"; font.pixelSize: Commons.Style.space(34); font.bold: true }
                    Label { text: root.current ? strings.t(root.category(root.current.weather_code)) : ""; color: root.muted }
                }
                Item { Layout.fillWidth: true }
                ColumnLayout {
                    Label { text: strings.t("feels").arg(root.current ? root.temp(root.current.apparent_temperature) : "—"); color: root.muted }
                    Label { text: strings.t("wind").arg(root.current ? root.rounded(root.current.wind_speed_10m, root.display.windUnit, 1) + " " + root.display.windUnit : "—"); color: root.muted }
                    Label { text: strings.t("pressure").arg(root.current ? root.rounded(root.current.surface_pressure, root.display.pressureUnit, 1) + " " + root.display.pressureUnit : "—"); color: root.muted }
                    Label { text: strings.t("humidity").arg(root.current ? root.number(root.current.relative_humidity_2m) : "—"); color: root.muted }
                }
            }
            Label { visible: root.errorKey !== "" || !!(root.report && root.report.stale); text: strings.t(root.errorKey || "stale"); Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Commons.Color.accent }
            Controls.ScrollView {
                id: scroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: availableWidth
                Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff
                Column {
                    id: forecastColumn
                    width: scroll.availableWidth
                    spacing: Commons.Style.space(3)
                    TemperatureChart {
                        id: temperatureChart
                        onHeaderFocused: header => root.revealHeader(header)
                        width: parent.width
                        days: root.chartDays
                        formatLocale: strings.formatLocale
                        valueSuffix: "°" + root.display.temperatureUnit
                        title: strings.t("temperature_chart")
                        maximumLabel: strings.t("maximum")
                        minimumLabel: strings.t("minimum")
                        weatherIcon: function(code) { return root.icon(code, false) }
                        weatherDescription: function(code) { return root.weatherDescription(code, false) }
                        sunshineLabel: strings.t("sunshine_legend")
                    }
                    WindChart {
                        id: windChart
                        language: root.display.language
                        unit: root.display.windUnit
                        width: parent.width
                        days: root.chartDays
                        formatLocale: strings.formatLocale
                        onHeaderFocused: header => root.revealHeader(header)
                    }
                    RainChart {
                        id: rainChart
                        language: root.display.language
                        unit: root.display.rainUnit
                        onHeaderFocused: header => root.revealHeader(header)
                        width: parent.width
                        days: root.chartDays
                        formatLocale: strings.formatLocale
                    }
                    Item {
                        width: parent.width
                        height: Commons.Style.space(38)
                        RowLayout {
                            anchors.fill: parent
                            Label { text: strings.t("forecast"); font.bold: true; Layout.fillWidth: true }
                            Label { text: strings.t("summary_units"); font.pixelSize: Commons.Style.font.caption; color: root.muted }
                        }
                    }
                    Repeater {
                        model: root.report ? root.report.days : []
                        Column {
                            id: day
                            required property var modelData
                            required property int index
                            property bool expanded: false
                            width: parent.width
                            Rectangle {
                                width: parent.width
                                height: Commons.Style.space(52)
                                radius: Commons.Style.cornerRadius
                                color: headerMouse.containsMouse || day.expanded || activeFocus ? Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.07) : "transparent"
                                border.width: activeFocus ? 1 : 0
                                border.color: Commons.Color.accent
                                activeFocusOnTab: true
                                onActiveFocusChanged: {
                                    if (!activeFocus) return
                                    var y = mapToItem(forecastColumn, 0, 0).y
                                    var view = scroll.contentItem
                                    if (y < view.contentY) view.contentY = y
                                    else if (y + height > view.contentY + view.height)
                                        view.contentY = Math.min(y + height - view.height, Math.max(0, view.contentHeight - view.height))
                                }
                                Accessible.role: Accessible.Button
                                Accessible.name: root.dayLabel(day.modelData.date, day.index)
                                Accessible.expandable: true
                                Accessible.expanded: day.expanded
                                Accessible.onPressAction: day.expanded = !day.expanded
                                Keys.onReturnPressed: day.expanded = !day.expanded
                                Keys.onEnterPressed: day.expanded = !day.expanded
                                Keys.onSpacePressed: day.expanded = !day.expanded
                                Item {
                                    anchors.fill: parent
                                    anchors.margins: Commons.Style.space(8)
                                    Label { text: day.expanded ? "⌄" : "›"; color: Commons.Color.accent; width: Commons.Style.space(14); anchors.verticalCenter: parent.verticalCenter }
                                    Column {
                                        anchors.left: parent.left
                                        anchors.leftMargin: Commons.Style.space(24)
                                        anchors.right: weatherSymbol.left
                                        anchors.rightMargin: Commons.Style.space(10)
                                        anchors.verticalCenter: parent.verticalCenter
                                        Label { width: parent.width; text: root.dayLabel(day.modelData.date, day.index); font.bold: day.index === 0 }
                                        Label { width: parent.width; text: strings.t(root.category(day.modelData.code)); color: root.muted; font.pixelSize: Commons.Style.font.caption }
                                    }
                                    WeatherSymbol {
                                        id: weatherSymbol
                                        anchors.right: temperatures.left
                                        anchors.rightMargin: Commons.Style.space(10)
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Commons.Style.space(32)
                                        text: root.icon(day.modelData.code, false)
                                        description: root.weatherDescription(day.modelData.code, false)
                                        // The header MouseArea owns row clicks and hover. Use its
                                        // pointer position so it cannot obscure the symbol tooltip.
                                        hoverActive: headerMouse.containsMouse && weatherSymbol.contains(headerMouse.mapToItem(weatherSymbol, headerMouse.mouseX, headerMouse.mouseY))
                                        horizontalAlignment: Text.AlignHCenter
                                        font.pixelSize: Commons.Style.space(23)
                                    }
                                    Row {
                                        id: temperatures
                                        anchors.right: rainfall.left
                                        anchors.rightMargin: Commons.Style.space(10)
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Commons.Style.space(100)
                                        Label { width: Commons.Style.space(42); text: root.temp(day.modelData.min); horizontalAlignment: Text.AlignRight }
                                        Label { width: Commons.Style.space(16); text: "/"; horizontalAlignment: Text.AlignHCenter }
                                        Label { width: Commons.Style.space(42); text: root.temp(day.modelData.max); horizontalAlignment: Text.AlignRight }
                                    }
                                    Label {
                                        id: rainfall
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Commons.Style.space(145)
                                        text: root.amount(day.modelData.rain) + " · " + root.number(day.modelData.probability) + " %"
                                        color: root.muted
                                        horizontalAlignment: Text.AlignRight
                                    }
                                }
                                MouseArea { id: headerMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { parent.forceActiveFocus(); day.expanded = !day.expanded } }
                            }
                            Column {
                                width: parent.width
                                visible: day.expanded
                                Label { width: parent.width; text: strings.t("hour_units"); height: Commons.Style.space(28); verticalAlignment: Text.AlignVCenter; color: root.muted; font.pixelSize: Commons.Style.font.caption }
                                Repeater {
                                    model: day.expanded ? root.forecastHours(day.modelData) : []
                                    RowLayout {
                                        required property var modelData
                                        width: parent.width
                                        height: Commons.Style.space(31)
                                        Label { text: root.timeLabel(modelData.time); Layout.minimumWidth: Layout.preferredWidth; Layout.maximumWidth: Layout.preferredWidth; Layout.preferredWidth: Commons.Style.space(58); color: root.muted }
                                        WeatherSymbol { text: root.icon(modelData.code, false); description: root.weatherDescription(modelData.code, false); horizontalAlignment: Text.AlignHCenter; Layout.minimumWidth: Layout.preferredWidth; Layout.maximumWidth: Layout.preferredWidth; Layout.preferredWidth: Commons.Style.space(25) }
                                        Label { text: strings.t(root.category(modelData.code)); Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 0; font.pixelSize: Commons.Style.font.caption }
                                        Label { text: root.temp(modelData.temp); Layout.minimumWidth: Layout.preferredWidth; Layout.maximumWidth: Layout.preferredWidth; Layout.preferredWidth: Commons.Style.space(48); horizontalAlignment: Text.AlignRight }
                                        Label { text: root.amount(modelData.rain) + " · " + root.number(modelData.probability) + " %"; Layout.minimumWidth: Layout.preferredWidth; Layout.maximumWidth: Layout.preferredWidth; Layout.preferredWidth: Commons.Style.space(140); horizontalAlignment: Text.AlignRight; color: root.muted }
                                        Label { text: root.rounded(modelData.wind, root.display.windUnit, 1) + " " + root.display.windUnit; Layout.minimumWidth: Layout.preferredWidth; Layout.maximumWidth: Layout.preferredWidth; Layout.preferredWidth: Commons.Style.space(78); horizontalAlignment: Text.AlignRight; color: root.muted }
                                    }
                                }
                            }
                        }
                    }

                }
            }
            Label {
                Layout.fillWidth: true
                text: strings.t("sources")
                wrapMode: Text.WordWrap
                color: root.muted
                font.pixelSize: Commons.Style.font.caption
            }
            RowLayout {
                Label { text: root.report ? strings.t("updated").arg(root.timeLabel(root.report.updated.slice(11, 16))).arg(root.report.timezone || "Europe/Vienna") : ""; color: root.muted; font.pixelSize: Commons.Style.font.caption; Layout.fillWidth: true }
                Label { text: strings.t("uncertainty"); color: root.muted; font.pixelSize: Commons.Style.font.caption }
            }
        }
    }
}
