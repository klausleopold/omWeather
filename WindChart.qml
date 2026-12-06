import QtQuick
import qs.Commons as Commons

TemperatureChart {
    id: root
    property string language: "system"
    property string unit: "km/h"
    LocalStrings { id: strings; language: root.language }
    title: strings.t("wind_chart").arg(unit)
    maximumLabel: strings.t("gusts")
    minimumLabel: strings.t("wind_speed")
    upperField: "gusts"
    lowerField: "wind"
    decorations: false
    valueSuffix: ""
    tickSuffix: ""
    tickStep: unit === "m/s" ? 2 : 10
    zeroBaseline: true
    caption: strings.t("wind_chart_caption").arg(unit)
}
