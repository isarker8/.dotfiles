pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var allTags: []
    property bool overviewActive: false

    property string focusedTitle: ""
    property string focusedAppId: ""
    property string focusedMonitor: ""

    function findOverview(value) {
        if (Array.isArray(value))
            return value.some(item => root.findOverview(item))
        if (value && typeof value === "object") {
            if (Number(value.index) === 0 && value.is_active === true)
                return true
            if (Array.isArray(value.active_tags)
                    && value.active_tags.length === 1
                    && Number(value.active_tags[0]) === 0)
                return true
            return Object.keys(value).some(key => root.findOverview(value[key]))
        }
        return false
    }

    property Process tagsProcess: Process {
        command: ["mmsg", "watch", "all-tags"]

        stdout: SplitParser {
            onRead: data => {
                try {
                    const event = JSON.parse(data)
                    if (event.all_tags !== undefined) {
                        root.allTags = event.all_tags
                        root.overviewActive = root.findOverview(event)
                    }
                } catch (error) {
                    console.warn("MangoWM tags JSON:", error)
                }
            }
        }

        onExited: (code, status) => {
            console.warn("MangoWM all-tags exited:", code)
        }
    }

    property Process focusProcess: Process {
        command: ["mmsg", "watch", "focusing-client"]

        stdout: SplitParser {
            onRead: data => {
                try {
                    const client = JSON.parse(data)
                    root.focusedTitle = client.title || ""
                    root.focusedAppId = client.appid || ""
                    root.focusedMonitor = client.monitor || ""
                } catch (error) {
                    console.warn("MangoWM focus JSON:", error)
                }
            }
        }

        onExited: (code, status) => {
            console.warn("MangoWM focusing-client exited:", code)
        }
    }

    Component.onCompleted: {
        tagsProcess.running = true
        focusProcess.running = true
    }
}
