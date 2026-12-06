import QtQuick

TemperatureChart {
    id: root
    property string language: "system"
    property string unit: "m"
    LocalStrings { id: strings; language: root.language }
    title: strings.t("wave_chart").arg(unit)
    maximumLabel: strings.t("wave_height")
    minimumLabel: strings.t("swell")
    upperField: "height"
    lowerField: "swell"
    decorations: false
    marineDetails: true
    valueDecimals: 1
    tickDecimals: 1
    valueSuffix: ""
    tickSuffix: ""
    tickStep: unit === "ft" ? 2 : 0.5
    boundPadding: tickStep
    zeroBaseline: true
    periodLabel: "T (s)"
    directionLabel: strings.t("wave_dir_short")
    caption: strings.t("wave_caption")
}
