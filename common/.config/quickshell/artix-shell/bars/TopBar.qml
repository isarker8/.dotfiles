import Quickshell
import QtQuick
import Quickshell.Io

import "../config"
import "../services" as Services

Scope {
    // Reusable status-script component
    component ScriptStatus: Item {
        id: status
    
        required property string command
        property int interval: 2000
        property string value: ""
    
        Process {
            id: process
            command: ["/home/isarker/.local/bin/" + status.command]
    
            stdout: SplitParser {
                onRead: data => {
                    status.value = data.trim()
                }
            }
    
            onExited: (code, exitStatus) => {
                if (code !== 0)
                    console.warn(status.command, "exited with code", code)
            }
        }
    
        Timer {
            interval: status.interval
            running: true
            repeat: true
    
            onTriggered: {
                if (!process.running)
                    process.running = true
            }
        }
    
        Component.onCompleted: process.running = true
    }
    Appearance {
        id: appearance
    }

    // Status scripts
    ScriptStatus {
        id: timeStatus
        command: "sb-time"
        interval: 5000
    }

    ScriptStatus {
        id: dateStatus
        command: "sb-date"
        interval: 60000
    }

    ScriptStatus {
        id: volumeStatus
        command: "sb-volume"
    }

    ScriptStatus {
        id: backlightStatus
        command: "sb-backlight"
    }

    ScriptStatus {
        id: wifiStatus
        command: "sb-wifi"
    }

    ScriptStatus {
        id: bluetoothStatus
        command: "sb-bluetooth"
    }

    ScriptStatus {
        id: keyboardStatus
        command: "sb-layout"
    }

    ScriptStatus {
        id: ramStatus
        command: "sb-ram"
        interval: 5000
    }

    ScriptStatus {
        id: cpuStatus
        command: "sb-cpu"
        interval: 5000
    }

    ScriptStatus {
        id: disksStatus
        command: "sb-disks"
        interval: 600000
    }

    ScriptStatus {
        id: weatherStatus
        command: "sb-wttr"
        interval: 1800000
    }

    // Media player metadata

    QtObject {
        id: media
    
        property string text: ""
        property string playbackStatus: "Stopped"
    
        property string playbackGlyph:
            playbackStatus === "Playing" ? "󰏤" : "󰐊"
    
        property Process metadataProcess: Process {
            command: [
                "/usr/bin/playerctl",
                "metadata",
                "--format",
                "{{artist}} — {{title}}"
            ]
    
            stdout: SplitParser {
                onRead: data => {
                    media.text = data.trim()
                }
            }
        }
    
        property Process statusProcess: Process {
            command: [
                "/usr/bin/playerctl",
                "status"
            ]
    
            stdout: SplitParser {
                onRead: data => {
                    media.playbackStatus = data.trim()
                }
            }
    
            onExited: (code, status) => {
                if (code !== 0) {
                    media.playbackStatus = "Stopped"
                    media.text = ""
                }
            }
        }
    
        property Timer refreshTimer: Timer {
            interval: 2000
            running: true
            repeat: true
    
            onTriggered: {
                if (!media.metadataProcess.running)
                    media.metadataProcess.running = true
    
                if (!media.statusProcess.running)
                    media.statusProcess.running = true
            }
        }
    
        Component.onCompleted: {
            metadataProcess.running = true
            statusProcess.running = true
        }
    }


    // One bar per monitor
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWindow

            required property var modelData
            screen: modelData

            color: "transparent"

            anchors {
                top: true
                left: true
                right: true
            }

            margins {
                top: appearance.topMargin
                left: appearance.horizontalMargin
                right: appearance.horizontalMargin
            }

            implicitHeight: appearance.barHeight
            exclusiveZone: appearance.topReservedHeight

            // Workspace data for this monitor
            property var monitorTags: {
                const states = Services.Mango.allTags

                for (let i = 0; i < states.length; i++) {
                    if (states[i].monitor === modelData.name)
                        return states[i].tags
                }

                return []
            }

            // Currently active workspace layout
            property string activeLayout: {
                for (let i = 0; i < monitorTags.length; i++) {
                    if (monitorTags[i].is_active)
                        return monitorTags[i].layout
                }

                return ""
            }

            // LEFT PANEL
            Rectangle {
                id: leftPanel

                anchors {
                    left: parent.left
                    verticalCenter: parent.verticalCenter
                }

                width: leftContent.implicitWidth + 24
                height: appearance.barHeight

                radius: appearance.radius
                color: appearance.background

                Row {
                    id: leftContent

                    anchors.centerIn: parent
                    spacing: 10

                    // Workspaces
                    Row {
                        spacing: 3

                        Repeater {
                            model: barWindow.monitorTags

                            delegate: Rectangle {
                                required property var modelData

                                width: 19
                                height: 20
                                radius: 4

                                color: modelData.is_active
                                    ? appearance.accent
                                    : modelData.is_urgent
                                        ? "#B56F68"
                                        : "transparent"

                                Text {
                                    anchors.centerIn: parent

                                    text: modelData.index

                                    color: modelData.is_active
                                        ? appearance.background
                                        : appearance.foreground

                                    font.family: appearance.fontFamily
                                    font.pixelSize: appearance.fontSize - 2
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor

                                    onClicked: {
                                        Quickshell.execDetached([
                                            "mmsg",
                                            "dispatch",
                                            "view," + modelData.index
                                        ])
                                    }
                                }

                                Rectangle {
                                    width: 30
                                    height: 30
                                    radius: Appearance.radius
                                    color: "transparent"
                                
                                    Text {
                                        anchors.centerIn: parent
                                        text: ""
                                        color: Appearance.fg
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSize
                                    }
                                
//                                    MouseArea {
//                                        anchors.fill: parent
//                                        onClicked: Quickshell.execDetached([
//                                            "mmsg", "dispatch", "toggleoverview"
//                                        ])
//                                    }
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 120
                                    }
                                }
                            }
                        }
                    }

                    // MangoWM layout
                    Text {
                        anchors.verticalCenter: parent.verticalCenter

                        text: barWindow.activeLayout

                        color: appearance.accent
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize
                        font.bold: true
                    }

                    // Separator
                    Rectangle {
                        width: 1
                        height: 18
                        radius: 1
                        color: "#555555"

                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Media player
                    Row {
                        spacing: 7

                        anchors.verticalCenter: parent.verticalCenter

                        visible: media.text.length > 0

                        Text {
                            text: "󰐊"

                            color: appearance.accent
                            font.family: appearance.fontFamily
                            font.pixelSize: 15

                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: media.text

                            color: appearance.foreground
                            font.family: appearance.fontFamily
                            font.pixelSize: appearance.fontSize - 1

                            width: 190
                            elide: Text.ElideRight

                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: "󰒮"

                            color: appearance.muted
                            font.family: appearance.fontFamily
                            font.pixelSize: 15

                            anchors.verticalCenter: parent.verticalCenter

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor

                                onClicked: {
                                    Quickshell.execDetached([
                                        "playerctl", "previous"
                                    ])
                                }
                            }
                        }

                        Text {
                            text: media.playbackGlyph
                        
                            color: appearance.muted
                            font.family: appearance.fontFamily
                            font.pixelSize: 15
                        
                            anchors.verticalCenter: parent.verticalCenter
                        
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                        
                                onClicked: {
                                    Quickshell.execDetached([
                                        "/usr/bin/playerctl", "play-pause"
                                    ])
                                }
                            }
                        }

                        Text {
                            text: "󰒭"

                            color: appearance.muted
                            font.family: appearance.fontFamily
                            font.pixelSize: 15

                            anchors.verticalCenter: parent.verticalCenter

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor

                                onClicked: {
                                    Quickshell.execDetached([
                                        "playerctl", "next"
                                    ])
                                }
                            }
                        }
                    }
                }
            }

            // CENTRE PANEL
            Rectangle {
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    verticalCenter: parent.verticalCenter
                 }
                
                 width: Math.min(titleText.implicitWidth + 24, 700)
                 height: appearance.barHeight
             
                 radius: appearance.radius
                 color: appearance.background
             
                 Behavior on width {
                     NumberAnimation {
                         duration: 150
                         easing.type: Easing.OutCubic
                     }
                 }
             
                 Text {
                     id: titleText
             
                     anchors {
                         fill: parent
                         leftMargin: 12
                         rightMargin: 12
                     }
             
                     text: Services.Mango.focusedTitle || "Desktop"
             
                     color: appearance.foreground
                     font.family: appearance.fontFamily
                     font.pixelSize: appearance.fontSize
             
                     horizontalAlignment: Text.AlignHCenter
                     verticalAlignment: Text.AlignVCenter
             
                     elide: Text.ElideRight
                 }
            }

            // RIGHT PANEL
            Rectangle {
                id: rightPanel

                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }

                width: rightContent.implicitWidth + 24
                height: appearance.barHeight

                radius: appearance.radius
                color: appearance.background

                Row {
                    id: rightContent

                    anchors.centerIn: parent
                    spacing: 10

                    // First item appears at the rightmost edge
                    layoutDirection: Qt.RightToLeft

                    Repeater {
                        model: [
                            timeStatus,
                            dateStatus,
                            volumeStatus,
                            backlightStatus,
                            wifiStatus,
                            bluetoothStatus,
                            keyboardStatus,
                            ramStatus,
                            cpuStatus,
                            disksStatus,
                            weatherStatus
                        ]

                        delegate: Text {
                            required property var modelData

                            text: modelData.value

                            color: appearance.foreground
                            font.family: appearance.fontFamily
                            font.pixelSize: appearance.fontSize - 1

                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }
        }
    }
}

