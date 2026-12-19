pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var allTags: []

    property string focusedTitle: ""
    property string focusedAppId: ""
    property string focusedMonitor: ""

    property Process tagsProcess: Process {
        command: ["mmsg", "watch", "all-tags"]

        stdout: SplitParser {
            onRead: data => {
                try {
                    const event = JSON.parse(data)

                    if (event.all_tags !== undefined)
                        root.allTags = event.all_tags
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

