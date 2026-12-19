import Quickshell
import QtQml
import "services" as Services
import "bars"

Scope {
    Component.onCompleted: {
        console.log("Wi-Fi:", Services.Status.wifiConnected,
                    Services.Status.wifiSignal)
        console.log("Bluetooth:", Services.Status.bluetoothEnabled)
        console.log("Volume:", Services.Status.volume,
                    "Muted:", Services.Status.muted)
        console.log("Media:", Services.Status.trackTitle,
                    "-", Services.Status.trackArtist)
    }
    TopBar {}
}

