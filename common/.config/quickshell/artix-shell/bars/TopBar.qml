import Quickshell
import QtQuick
import Quickshell.Io

import "../config"
import "../services" as Services

Scope {
    id: root

    Appearance {
        id: appearance
    }

    // Script-backed values are used only where there is no native Quickshell
    // service. Native PipeWire, NetworkManager, BlueZ and MPRIS values below
    // update from their own events rather than being polled.
    component ScriptStatus: Item {
        id: status

        required property string command
        property int interval: 0
        property string value: ""

        property var extraArgs: []
        property var queuedArgs: null

        function refresh(args) {
            const next = args || []
            if (process.running) {
                if (args && args.length)
                    queuedArgs = next
                return
            }
            extraArgs = next
            process.running = true
        }

        Process {
            id: process
            command: ["/home/isarker/.local/bin/" + status.command].concat(status.extraArgs)

            stdout: SplitParser {
                onRead: data => status.value = data.trim()
            }

            onExited: (code, exitStatus) => {
                process.running = false
                if (code !== 0)
                    console.warn(status.command, "exited with code", code)
                if (status.queuedArgs !== null) {
                    const next = status.queuedArgs
                    status.queuedArgs = null
                    status.extraArgs = next
                    Qt.callLater(() => process.running = true)
                }
            }
        }

        Timer {
            interval: status.interval
            running: status.interval > 0
            repeat: true
            onTriggered: status.refresh()
        }

        Component.onCompleted: status.refresh()
    }

    component ClickableStatus: Text {
        signal leftClicked()
        signal rightClicked()
        signal middleClicked()
        signal wheelUp()
        signal wheelDown()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor

            onClicked: mouse => {
                if (mouse.button === Qt.LeftButton)
                    parent.leftClicked()
                else if (mouse.button === Qt.RightButton)
                    parent.rightClicked()
                else if (mouse.button === Qt.MiddleButton)
                    parent.middleClicked()
            }

            onWheel: wheel => {
                if (wheel.angleDelta.y > 0)
                    parent.wheelUp()
                else if (wheel.angleDelta.y < 0)
                    parent.wheelDown()
                wheel.accepted = true
            }
        }
    }

    function runScript(name, args) {
        const command = ["/home/isarker/.local/bin/" + name]
        for (let i = 0; i < args.length; ++i)
            command.push(args[i])
        Quickshell.execDetached(command)
    }

    function runSystem(command) {
        Quickshell.execDetached(command)
    }

    function brightnessGlyph(percent) {
        if (percent <= 14) return "󰃞"
        if (percent <= 28) return "󰃟"
        if (percent <= 57) return "󰃝"
        return "󰃠"
    }

    function layoutGlyph(layout) {
        switch (layout) {
        case "T": return ""
        case "S": return "󰹳"
        case "VS": return "󰹹"
        case "F": return ""
        case "M": return ""
        default: return layout
        }
    }

    // Script refresh intervals follow the Waybar configuration.
    ScriptStatus { id: timeStatus; command: "sb-time"; interval: 5000 }
    ScriptStatus { id: dateStatus; command: "sb-date"; interval: 60000 }
    ScriptStatus { id: ramStatus; command: "sb-ram"; interval: 5000 }
    ScriptStatus { id: cpuStatus; command: "sb-cpu"; interval: 5000 }
    ScriptStatus { id: disksStatus; command: "sb-disks"; interval: 30000 }
    ScriptStatus { id: weatherStatus; command: "sb-wttr"; interval: 1800000 }

    // Keyboard layout is a regular cache file written by your layout script.
    FileView {
        id: keyboardLayoutFile
        path: "/home/isarker/.cache/current-layout"
        watchChanges: true
        onFileChanged: reload()
    }

    // Brightness is exposed by the AMD backlight sysfs interface.
    // FileView watches for changes; the short fallback refresh accommodates
    // sysfs implementations which do not emit filesystem watcher events.
    FileView {
        id: brightnessFile
        path: "/sys/class/backlight/amdgpu_bl1/brightness"
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: maxBrightnessFile
        path: "/sys/class/backlight/amdgpu_bl1/max_brightness"
        watchChanges: true
        onFileChanged: reload()
    }

    property int brightnessPercent: {
        const current = Number(brightnessFile.text())
        const maximum = Number(maxBrightnessFile.text())
        if (!maximum || !Number.isFinite(current) || !Number.isFinite(maximum))
            return 0
        return Math.round(current / maximum * 100)
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            brightnessFile.reload()
            maxBrightnessFile.reload()
        }
    }

    // One top panel per screen.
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

            property var monitorTags: {
                const states = Services.Mango.allTags
                for (let i = 0; i < states.length; ++i) {
                    if (states[i].monitor === modelData.name)
                        return states[i].tags
                }
                return []
            }

            property string activeLayout: {
                for (let i = 0; i < monitorTags.length; ++i) {
                    if (monitorTags[i].is_active)
                        return monitorTags[i].layout
                }
                return ""
            }

            // LEFT PANEL
            Rectangle {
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

                    ClickableStatus {
                        text: ""
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runSystem(["setsid", "-f", "powermenu"])
                    }

                    // Preserve the existing MangoWM workspace indicators.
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
                                        ? appearance.urgent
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
                                    onClicked: root.runSystem([
                                        "mmsg", "dispatch",
                                        "view," + modelData.index
                                    ])
                                }

                                Behavior on color {
                                    ColorAnimation { duration: 120 }
                                }
                            }
                        }
                    }

                    // Overview control is separate from the workspace delegates.
                    ClickableStatus {
                        text: ""
                        visible: Services.Mango.overviewActive
                        color: appearance.muted
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runSystem([
                            "mmsg", "dispatch", "toggleoverview"
                        ])
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.layoutGlyph(barWindow.activeLayout)
                        visible: !Services.Mango.overviewActive
                        color: appearance.accent
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize
                        font.bold: true
                    }

                    Rectangle {
                        width: 1
                        height: 18
                        radius: 1
                        color: appearance.border
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Native MPRIS metadata and controls.
                    Row {
                        spacing: 7
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Services.Status.trackTitle.length > 0

                        Text {
                            text: Services.Status.isPlaying ? "󰏤" : "󰐊"
                            color: appearance.accent
                            font.family: appearance.fontFamily
                            font.pixelSize: 15
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: Services.Status.trackArtist.length > 0
                                ? Services.Status.trackArtist + " — " + Services.Status.trackTitle
                                : Services.Status.trackTitle
                            color: appearance.foreground
                            font.family: appearance.fontFamily
                            font.pixelSize: appearance.fontSize - 1
                            width: 190
                            elide: Text.ElideRight
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        ClickableStatus {
                            text: "󰒮"
                            color: appearance.muted
                            font.family: appearance.fontFamily
                            font.pixelSize: 15
                            anchors.verticalCenter: parent.verticalCenter
                            onLeftClicked: Services.Status.previousTrack()
                        }

                        ClickableStatus {
                            text: Services.Status.isPlaying ? "󰏤" : "󰐊"
                            color: appearance.muted
                            font.family: appearance.fontFamily
                            font.pixelSize: 15
                            anchors.verticalCenter: parent.verticalCenter
                            onLeftClicked: Services.Status.togglePlayback()
                        }

                        ClickableStatus {
                            text: "󰒭"
                            color: appearance.muted
                            font.family: appearance.fontFamily
                            font.pixelSize: 15
                            anchors.verticalCenter: parent.verticalCenter
                            onLeftClicked: Services.Status.nextTrack()
                        }
                    }
                }
            }

            // CENTRE PANEL: naturally sized to the title, capped at 700px.
            Rectangle {
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    verticalCenter: parent.verticalCenter
                }

                width: Math.min(titleText.implicitWidth + 24, 700)
                height: appearance.barHeight
                radius: appearance.radius
                color: appearance.background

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

            // RIGHT PANEL. RTL makes the first item the rightmost item.
            Rectangle {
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
                    layoutDirection: Qt.RightToLeft

                    ClickableStatus {
                        text: timeStatus.value
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onRightClicked: timeStatus.refresh(["--right"])
                    }

                    ClickableStatus {
                        text: dateStatus.value
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: dateStatus.refresh(["--left"])
                        onRightClicked: dateStatus.refresh(["--right"])
                    }

                    ClickableStatus {
                        text: Services.Status.muted
                            ? "󰝟 Muted"
                            : "󰕾 " + Math.round(Services.Status.volume * 100) + "%"
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: Services.Status.toggleMute()
                        onRightClicked: root.runSystem(["setsid", "-f", "pavucontrol"])
                        onMiddleClicked: root.runSystem(["setsid", "-f", "audio"])
                        onWheelUp: Services.Status.setVolume(Services.Status.volume + 0.05)
                        onWheelDown: Services.Status.setVolume(Services.Status.volume - 0.05)
                    }

                    ClickableStatus {
                        text: root.brightnessGlyph(root.brightnessPercent) + " " + root.brightnessPercent + "%"
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runScript("sb-backlight", ["--left"])
                        onRightClicked: root.runScript("sb-backlight", ["--right"])
                        onWheelUp: root.runScript("sb-backlight", ["up"])
                        onWheelDown: root.runScript("sb-backlight", ["down"])
                    }

                    ClickableStatus {
                        text: !Services.Status.wifiConnected ? "󰤭"
                            : Services.Status.wifiSignal >= 0.75 ? "󰤨"
                            : Services.Status.wifiSignal >= 0.45 ? "󰤥"
                            : Services.Status.wifiSignal >= 0.20 ? "󰤢" : "󰤟"
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runSystem(["setsid", "-f", "wifi", "-r"])
                    }

                    ClickableStatus {
                        text: Services.Status.bluetoothEnabled ? "󰂯" : "󰂲"
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runSystem(["setsid", "-f", "bluetooth", "-r"])
                    }

                    ClickableStatus {
                        text: keyboardLayoutFile.text().trim() === "ara"
                            ? " 󱌨"
                            : " GB"
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runSystem(["toggle-layout"])
                    }

                    ClickableStatus {
                        text: ramStatus.value
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runScript("sb-ram", ["--left"])
                    }

                    ClickableStatus {
                        text: cpuStatus.value
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runScript("sb-cpu", ["--left"])
                    }

                    ClickableStatus {
                        text: disksStatus.value
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: disksStatus.refresh(["--left"])
                        onRightClicked: disksStatus.refresh(["--right"])
                        onWheelUp: disksStatus.refresh(["--scroll-up"])
                        onWheelDown: disksStatus.refresh(["--scroll-down"])
                    }

                    ClickableStatus {
                        text: weatherStatus.value
                        color: appearance.foreground
                        font.family: appearance.fontFamily
                        font.pixelSize: appearance.fontSize - 1
                        anchors.verticalCenter: parent.verticalCenter
                        onLeftClicked: root.runScript("sb-wttr", ["--left"])
                    }
                }
            }
        }
    }
}
