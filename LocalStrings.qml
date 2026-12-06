import QtQuick
import Quickshell.Io
import qs.Commons as Commons

Item {
    id: root
    visible: false
    property string language: "system"
    readonly property string effectiveLanguage: language === "system" ? (Commons.I18n.language.split("-")[0] === "de" ? "de" : "en") : language
    readonly property string formatLocale: language === "system" ? Commons.I18n.formatLocale : effectiveLanguage === "de" ? "de_DE" : "en_US"
    readonly property var catalog: parse(file.text())
    function parse(text) { try { return JSON.parse(text) } catch (e) { return ({}) } }
    function t(key) { return catalog[key] || key }
    FileView {
        id: file
        path: Qt.resolvedUrl("i18n/" + root.effectiveLanguage + ".json")
        preload: true
    }
}
