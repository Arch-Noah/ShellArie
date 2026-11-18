pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Luminosité de l'écran intégré, partagée par tous les écrans / widgets.
// Aucun processus permanent : détection unique du périphérique (processus court),
// puis lecture + surveillance du fichier sysfs via FileView (inotify interne à Quickshell).
Singleton {
    id: root

    // Nom du périphérique dans /sys/class/backlight ("" tant que non détecté / absent)
    property string device: ""
    property int maxBrightness: 0
    property int rawBrightness: 0

    readonly property bool available: device !== "" && maxBrightness > 0
    // Pourcentage 0-100 (0 si indisponible)
    readonly property int percent: available ? Math.round(rawBrightness * 100 / maxBrightness) : 0

    // Applique un pourcentage (coalescé : un seul brightnessctl par rafale de déplacements du curseur)
    function setPercent(pct: int): void {
        setTimer.target = Math.max(0, Math.min(100, Math.round(pct)));
        setTimer.restart();
    }

    Timer {
        id: setTimer
        property int target: 0
        interval: 40
        onTriggered: Quickshell.execDetached(["brightnessctl", "s", target + "%", "-q"])
    }

    // Détection du périphérique : s'exécute une fois puis se termine
    Process {
        running: true
        command: ["sh", "-c", "ls -1 /sys/class/backlight | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: root.device = text.trim()
        }
    }

    FileView {
        path: root.device ? `/sys/class/backlight/${root.device}/max_brightness` : ""
        printErrors: false
        onLoaded: root.maxBrightness = parseInt(text().trim()) || 0
    }

    FileView {
        id: currentReader

        path: root.device ? `/sys/class/backlight/${root.device}/brightness` : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.rawBrightness = parseInt(text().trim()) || 0
    }
}
