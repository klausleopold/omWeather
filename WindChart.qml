import QtQuick
import qs.Commons as Commons

TemperatureChart {
    Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
    title: strings.t("wind_chart")
    maximumLabel: strings.t("gusts")
    minimumLabel: strings.t("wind_speed")
    upperField: "gusts"
    lowerField: "wind"
    decorations: false
    valueSuffix: ""
    tickSuffix: ""
    tickStep: 10
    zeroBaseline: true
    caption: strings.t("wind_chart_caption")
}
