import QtQuick
import Quickshell
import Quickshell.Io

Item {
    visible: false
    width: 0
    height: 0
    id: root

    // Read pywal's generated palette. FileView watches for wallpaper/theme changes.
    property var wal: {
        try {
            return JSON.parse(paletteFile.text())
        } catch (error) {
            return ({})
        }
    }

    FileView {
        id: paletteFile
        path: "/home/isarker/.cache/wal/colors.json"
        watchChanges: true
        onFileChanged: reload()
    }

    readonly property color background: wal.special
        ? wal.special.background : "#212324"
    readonly property color foreground: wal.special
        ? wal.special.foreground : "#c7c8c8"
    readonly property color muted: wal.colors && wal.colors.color8
        ? wal.colors.color8 : "#90837b"
    readonly property color accent: wal.colors && wal.colors.color4
        ? wal.colors.color4 : "#A99990"
    readonly property color urgent: wal.colors && wal.colors.color1
        ? wal.colors.color1 : "#B56F68"
    readonly property color border: wal.colors && wal.colors.color8
        ? wal.colors.color8 : "#555555"

    // Typography
    readonly property string fontFamily: "Iosevka Nerd Font Propo"
    readonly property int fontSize: 15

    // Geometry
    readonly property int barHeight: 40
    readonly property int topMargin: 10
    readonly property int horizontalMargin: 12
    readonly property int radius: 9

    // Reserved space
    readonly property int topReservedHeight: 50
}
