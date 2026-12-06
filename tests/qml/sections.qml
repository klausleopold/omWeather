import QtQuick
import QtTest
import Quickshell
import Plugin

ShellRoot {
    FloatingWindow {
        id: window
        implicitWidth: 620
        implicitHeight: 500
        Plugin.SectionSettings {
            id: settings
            width: parent.width
            preferences: defaults()
            translate: function(key) { return key === "section_move" ? "Move %1" : key }
            onChange: (key, value) => {
                var next = Object.assign({}, preferences)
                next[key] = value
                preferences = next
            }
            onReset: preferences = defaults()
            function defaults() {
                var keys = ["temperature","wind","rain","forecast","waves"]
                var result = {sectionOrder: keys}
                keys.forEach(function(key) {
                    result[key+"Visible"] = true
                    result[key+"Expanded"] = true
                })
                return result
            }
        }
        TestEvent { id: events }
        property var rows: null
        function check(condition, message) {
            if (!condition) { console.error("OMWEATHER_TEST_FAIL " + message); Qt.quit(); return false }
            return true
        }
        Timer {
            interval: 800
            running: true
            onTriggered: {
                window.rows = settings.children.find(x => x.children.filter(c => c.modelData !== undefined).length === 5)
                var rows = window.rows
                if (!window.check(!!rows, "five rendered rows")) return
                var entries = rows.children.filter(x => x.modelData !== undefined)
                var first = entries[0], last = entries[4]
                var y0 = last.y + last.height/2, y1 = first.y + first.height/2
                events.mousePress(rows, 20, y0, Qt.LeftButton, Qt.NoModifier, 20)
                events.mouseMove(rows, 20, (y0+y1)/2, 20, Qt.LeftButton, Qt.NoModifier)
                events.mouseMove(rows, 20, y1, 20, Qt.LeftButton, Qt.NoModifier)
                events.mouseRelease(rows, 20, y1, Qt.LeftButton, Qt.NoModifier, 20)
                if (!window.check(settings.order.join(",") === "waves,temperature,wind,rain,forecast", "drag last to first")) return
                keyboard.start()
            }
        }
        Timer {
            id: keyboard
            interval: 200
            onTriggered: {
                events.keyClick(Qt.Key_Down, Qt.NoModifier, 20)
                if (!window.check(settings.order.join(",") === "temperature,waves,wind,rain,forecast", "focused row moves down")) return
                toggleTest.start()
            }
        }
        Timer {
            id: toggleTest
            interval: 200
            onTriggered: {
                // Tab from the retained grip focus to the visibility switch.
                events.keyClick(Qt.Key_Tab, Qt.NoModifier, 20)
                events.keyClick(Qt.Key_Space, Qt.NoModifier, 20)
                if (!window.check(!settings.preferences.wavesVisible, "keyboard visibility toggle")) return
                console.log("OMWEATHER_TEST_PASS")
                Qt.quit()
            }
        }
    }
}
