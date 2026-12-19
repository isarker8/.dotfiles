
import QtQuick

QtObject {
    // Colours
    readonly property color background: "#212324"
    readonly property color foreground: "#c7c8c8"
    readonly property color muted: "#90837b"
    readonly property color accent: "#A99990"

    // Typography
    readonly property string fontFamily: "Iosevka Nerd Font Propo"
    readonly property int fontSize: 15

    // Geometry
    readonly property int barHeight: 40
    readonly property int topMargin: 10
    readonly property int horizontalMargin: 12
    readonly property int bottomMargin: 12
    readonly property int radius: 9

    // Panel widths
    readonly property int leftCollapsedWidth: 190

    readonly property int rightCollapsedWidth: 340

    readonly property int centerWidth: 200

    // Reserved space
    readonly property int topReservedHeight: 50

}

