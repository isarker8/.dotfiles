
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

QtObject {
    id: root

    // ── NetworkManager ─────────────────────────────────────

    readonly property var wifiDevice: {
        return Networking.devices.values.find(
            device => device.type === DeviceType.Wifi
        ) ?? null
    }

    readonly property bool wifiConnected:
        wifiDevice !== null && wifiDevice.connected

    readonly property var connectedWifi: {
        if (!wifiDevice)
            return null

        return wifiDevice.networks.values.find(
            network => network.connected
        ) ?? null
    }

    readonly property real wifiSignal:
        connectedWifi ? connectedWifi.signalStrength : 0

    // ── Bluetooth / BlueZ ──────────────────────────────────

    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter

    readonly property bool bluetoothEnabled:
        bluetoothAdapter !== null && bluetoothAdapter.enabled

    // ── PipeWire ───────────────────────────────────────────

    readonly property var audioSink: Pipewire.defaultAudioSink

    property PwObjectTracker audioTracker: PwObjectTracker {
        objects: root.audioSink ? [root.audioSink] : []
    }

    readonly property real volume:
        audioSink && audioSink.audio
            ? audioSink.audio.volume
            : 0

    readonly property bool muted:
        audioSink && audioSink.audio
            ? audioSink.audio.muted
            : true

    function setVolume(value) {
        if (audioSink && audioSink.audio)
            audioSink.audio.volume = Math.max(0, Math.min(1, value))
    }

    function toggleMute() {
        if (audioSink && audioSink.audio)
            audioSink.audio.muted = !audioSink.audio.muted
    }

    // ── MPRIS media ────────────────────────────────────────

    readonly property var mediaPlayer: {
        const players = Mpris.players.values

        return players.find(player => player.isPlaying)
            ?? players[0]
            ?? null
    }

    readonly property string trackTitle:
        mediaPlayer ? mediaPlayer.trackTitle : ""

    readonly property string trackArtist:
        mediaPlayer ? mediaPlayer.trackArtist : ""

    readonly property bool isPlaying:
        mediaPlayer !== null && mediaPlayer.isPlaying

    readonly property bool canGoPrevious:
        mediaPlayer !== null && mediaPlayer.canGoPrevious

    readonly property bool canGoNext:
        mediaPlayer !== null && mediaPlayer.canGoNext

    readonly property bool canTogglePlaying:
        mediaPlayer !== null && mediaPlayer.canTogglePlaying

    function previousTrack() {
        if (mediaPlayer && mediaPlayer.canGoPrevious)
            mediaPlayer.previous()
    }

    function togglePlayback() {
        if (mediaPlayer && mediaPlayer.canTogglePlaying)
            mediaPlayer.togglePlaying()
    }

    function nextTrack() {
        if (mediaPlayer && mediaPlayer.canGoNext)
            mediaPlayer.next()
    }
}

