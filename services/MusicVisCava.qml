// Adapté de Nebula (modules/services/ServiceCava.qml) par iamSt3el,
// https://github.com/iamSt3el/Nebula, sous licence GPL-3.0.
// Lance cava tant qu'au moins un consommateur l'a retenu (retain/release).
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Valeurs 0.0–1.0, une par barre
    property var cavaData: []

    readonly property int bars: 60
    readonly property int fps: 30
    readonly property real attackAt30: 0.6
    readonly property real decayAt30: 0.15
    readonly property real attackFactor: 1 - Math.pow(1 - root.attackAt30, 30 / root.fps)
    readonly property real decayFactor: 1 - Math.pow(1 - root.decayAt30, 30 / root.fps)

    property int _refCount: 0

    function retain() {
        root._refCount++;
    }

    function release() {
        if (root._refCount > 0)
            root._refCount--;
        if (root._refCount === 0)
            root.cavaData = [];
    }

    Process {
        id: cavaProc

        running: root._refCount > 0
        command: ["sh", "-c", `
cava -p /dev/stdin <<'CAVAEOF'
[general]
bars = ${root.bars}
framerate = ${root.fps}
autosens = 1

[input]
method = pulse

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
bar_delimiter = 59
channels = mono
mono_option = average

[smoothing]
monstercat = 1.5
waves = 0
gravity = 100
noise_reduction = 0.20

[eq]
1 = 1
2 = 1
3 = 1
4 = 1
5 = 1
CAVAEOF
        `]

        stdout: SplitParser {
            onRead: data => {
                const newPoints = data.split(";").map(p => parseFloat(p.trim()) / 1000).filter(p => !isNaN(p));
                if (newPoints.length === 0)
                    return;

                // Lissage attaque / retombée, ou initialisation du tableau
                if (root.cavaData.length !== newPoints.length) {
                    root.cavaData = newPoints;
                    return;
                }
                const smoothed = [];
                for (let i = 0; i < newPoints.length; i++) {
                    const prev = root.cavaData[i];
                    const next = newPoints[i];
                    const k = next > prev ? root.attackFactor : root.decayFactor;
                    smoothed.push(prev + (next - prev) * k);
                }
                root.cavaData = smoothed;
            }
        }
    }
}
