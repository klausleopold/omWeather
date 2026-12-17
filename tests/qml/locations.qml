import QtQuick
import QtTest
import Quickshell
import qs.Commons as Commons
import Plugin

ShellRoot {
    FloatingWindow {
        id: window
        implicitWidth: 560
        implicitHeight: 240
        color: Commons.Color.popups.background
        property string removed: ""
        Plugin.LocalStrings { id: strings; language: "de" }
        Plugin.SavedLocations {
            id: settings
            width: parent.width
            busy: false
            translate: key => strings.t(key)
            currentValue: "a"
            locations: [{name:"Wien", value:"a"}, {name:"<img src=x> Graz", value:"b"}, {name:"Linz", value:"c"}]
            onRemoveRequested: value => window.removed = value
        }
        TestEvent { id: events }
        function check(ok, message) {
            if (!ok) { console.error("OMWEATHER_TEST_FAIL " + message); Qt.quit() }
            return ok
        }
        function key(code) { events.keyClick(code, Qt.NoModifier, 20) }
        Timer {
            running: true
            interval: 600
            onTriggered: {
                settings.children[0].forceActiveFocus()
                window.key(Qt.Key_Return)
                if (!window.check(settings.expanded, "open with Return")) return
                window.key(Qt.Key_Tab)
                window.key(Qt.Key_Space)
                if (!window.check(settings.pendingValue === "b" && !window.removed, "skip active and ask first")) return
                window.key(Qt.Key_Return)
                if (!window.check(!settings.pendingValue && !window.removed, "cancel by default")) return
                window.key(Qt.Key_Return)
                window.key(Qt.Key_Escape)
                if (!window.check(!settings.pendingValue && !window.removed, "Escape cancels")) return
                window.key(Qt.Key_Tab)
                window.key(Qt.Key_Return)
                if (!window.check(settings.pendingValue === "c", "focus restored after Escape")) return
                window.key(Qt.Key_Tab)
                confirm.start()
            }
        }
        Timer {
            id: confirm
            interval: 250
            onTriggered: {
                window.key(Qt.Key_Return)
                if (!window.check(window.removed === "c" && settings.children[0].activeFocus, "confirm only selected row")) return
                var row = settings.children.find(c => c.modelData && c.modelData.value === "b")
                var button = row.children.find(c => c.visible && c.text === "Entfernen")
                if (!window.check(!!button && button.width > 0, "visible German remove button")) return
                events.mouseClick(button, button.width/2, button.height/2, Qt.LeftButton, Qt.NoModifier, 20)
                if (!window.check(settings.pendingValue === "b", "mouse opens confirmation")) return
                settings.visible = false
                settings.visible = true
                if (!window.check(!settings.pendingValue && !settings.expanded, "close resets confirmation")) return
                console.log("OMWEATHER_TEST_PASS")
                Qt.quit()
            }
        }
    }
}
