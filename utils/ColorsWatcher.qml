pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Watcher UNIQUE du fichier de couleurs (Paths.colorsFile).
// Un seul inotifywait pour toute la config : les composants qui lisent les couleurs
// (Styles, MatugenColors...) s'abonnent au signal changed() au lieu de lancer le leur.
Singleton {
    id: root

    // Émis (avec un debounce de 50 ms) à chaque écriture du fichier de couleurs.
    signal changed

    Timer {
        id: debounce
        interval: 50
        repeat: false
        onTriggered: root.changed()
    }

    Process {
        id: watcher
        command: ["inotifywait", "-q", "-m", "-e", "close_write,moved_to,create", "--include", Paths.colorsRegex, Paths.colorsDir]
        running: true
        // inotifywait peut mourir (dossier supprimé...) : on le relance
        onRunningChanged: if (!running) restart.start()
        stdout: SplitParser {
            onRead: debounce.restart()
        }
    }

    Timer {
        id: restart
        interval: 2000
        onTriggered: watcher.running = true
    }
}
