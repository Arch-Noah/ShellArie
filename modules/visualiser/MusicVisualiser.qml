// Adapté de Nebula (modules/components/MusicVis/Vis.qml) par iamSt3el,
// https://github.com/iamSt3el/Nebula, sous licence GPL-3.0.
// Vague audio collée à un bord de l'écran, dessinée par assets/shaders/musicvis.frag.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

PanelWindow {
    id: panelWindow

    // Réglages (valeurs par défaut de Nebula)
    // edge : "bottom", "top", "left", "right" ou "all" (cadre autour de l'écran)
    readonly property string edge: "bottom"
    readonly property int depth: 200
    // visStyle : "Wave", "Neon", "LED", "Chart" ou "String"
    readonly property string visStyle: "Wave"
    // visColor : "Primary", "Secondary", "Tertiary", "Two-tone", "Deep" ou "Warm"
    readonly property string visColor: "Primary"
    readonly property bool behind: true
    readonly property bool mirrorOn: false
    readonly property bool beatOn: true
    readonly property bool freqOn: true
    readonly property bool fadeOn: true
    readonly property real intensity: 0.75
    readonly property int stringGap: 12

    readonly property bool frame: panelWindow.edge === "all"
    readonly property bool vertical: panelWindow.edge === "left" || panelWindow.edge === "right"

    anchors {
        left: panelWindow.edge !== "right"
        right: panelWindow.edge !== "left"
        top: panelWindow.edge !== "bottom"
        bottom: panelWindow.edge !== "top"
    }
    implicitHeight: panelWindow.frame || panelWindow.vertical ? 0 : panelWindow.depth
    implicitWidth: panelWindow.vertical ? panelWindow.depth : 0

    property bool mapped: false
    visible: panelWindow.mapped
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.namespace: "shellarie:musicvis"
    WlrLayershell.layer: panelWindow.behind ? WlrLayer.Background : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function remap() {
        panelWindow.mapped = false;
        remapTimer.restart();
    }

    onBehindChanged: panelWindow.remap()

    // Cartographie différée : la vague doit apparaître après le fond d'écran
    Timer {
        id: remapTimer
        interval: 700
        running: true
        onTriggered: panelWindow.mapped = true
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            panelWindow.remap();
        }
    }

    readonly property color barColor: {
        switch (panelWindow.visColor) {
        case "Secondary":
            return Colours.palette.m3secondary;
        case "Tertiary":
            return Colours.palette.m3tertiary;
        case "Deep":
            return Colours.palette.m3primaryContainer;
        case "Warm":
            return Colours.palette.m3error;
        default:
            return Colours.palette.m3primary;
        }
    }
    readonly property color ghostColor: {
        switch (panelWindow.visColor) {
        case "Secondary":
            return Qt.alpha(Colours.palette.m3secondary, 0.3);
        case "Tertiary":
            return Qt.alpha(Colours.palette.m3tertiary, 0.3);
        case "Two-tone":
            return Qt.alpha(Colours.palette.m3tertiary, 0.45);
        case "Deep":
            return Qt.alpha(Colours.palette.m3primary, 0.5);
        case "Warm":
            return Qt.alpha(Colours.palette.m3error, 0.3);
        default:
            return Qt.alpha(Colours.palette.m3primary, 0.3);
        }
    }
    readonly property color highColor: panelWindow.visColor === "Tertiary" ? Colours.palette.m3primary : Colours.palette.m3tertiary

    Component.onCompleted: MusicVisCava.retain()
    Component.onDestruction: MusicVisCava.release()

    // Région d'entrée vide : les clics traversent la vague
    mask: Region {
        item: maskRect
        intersection: Intersection.Xor
    }

    Rectangle {
        id: maskRect
        anchors.fill: parent
        color: "transparent"
    }

    property real pulse: 0
    property real bassAvg: 0
    property double lastBeat: 0
    property double lastSound: Date.now()
    property bool quiet: false
    property real presence: panelWindow.fadeOn && panelWindow.quiet ? 0 : 1

    Behavior on presence {
        NumberAnimation {
            duration: panelWindow.presence > 0.5 ? 900 : 380
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.2, 0, 0, 1, 1, 1]
        }
    }

    NumberAnimation {
        id: pulseAnim
        target: panelWindow
        property: "pulse"
        from: 1
        to: 0
        duration: 420
        easing.type: Easing.OutCubic
    }

    Timer {
        interval: 400
        repeat: true
        running: panelWindow.fadeOn
        onTriggered: panelWindow.quiet = Date.now() - panelWindow.lastSound > 1800
    }

    function detectBeat(data, now) {
        const n = data.length;
        const k = Math.max(2, Math.round(n * 0.08));
        let bass = 0;
        for (let i = 0; i < k; i++)
            bass += data[i];
        bass /= k;
        const a = 1 - Math.pow(0.94, 30 / Math.max(1, MusicVisCava.fps));
        if (bass > 0.25 && bass > panelWindow.bassAvg * 1.4 + 0.06 && now - panelWindow.lastBeat > 200) {
            panelWindow.lastBeat = now;
            pulseAnim.restart();
        }
        panelWindow.bassAvg += (bass - panelWindow.bassAvg) * a;
    }

    function feed(data) {
        if (data.length < 2)
            return;
        const now = Date.now();
        if (Math.max(...data) > 0.04) {
            panelWindow.lastSound = now;
            panelWindow.quiet = false;
        }
        if (panelWindow.beatOn)
            panelWindow.detectBeat(data, now);
        if (!wave.visible)
            return;
        bandCanvas.values = data;
        bandCanvas.requestPaint();
    }

    Connections {
        target: MusicVisCava
        function onCavaDataChanged() {
            panelWindow.feed(MusicVisCava.cavaData);
        }
    }

    // Texture 256×1 : chaque barre est codée sur 16 bits dans les canaux rouge et vert
    Canvas {
        id: bandCanvas

        property var values: []

        width: 256
        height: 1
        smooth: false
        antialiasing: false
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, 256, 1);
            const v = bandCanvas.values;
            for (let i = 0; i < v.length && i < 256; i++) {
                const q = Math.round(Math.max(0, Math.min(1, v[i])) * 65535);
                ctx.fillStyle = Qt.rgba((q >> 8) / 255, (q & 255) / 255, 0, 1);
                ctx.fillRect(i, 0, 1, 1);
            }
        }
    }

    ShaderEffectSource {
        id: bandSource
        width: 256
        height: 1
        sourceItem: bandCanvas
        hideSource: true
        live: true
        smooth: false
        visible: false
    }

    Item {
        id: stage

        anchors.centerIn: parent
        width: panelWindow.vertical ? panelWindow.height : panelWindow.width
        height: panelWindow.frame ? panelWindow.height : panelWindow.depth
        rotation: panelWindow.edge === "left" ? 90 : panelWindow.edge === "right" ? -90 : 0
        transform: Scale {
            origin.x: stage.width / 2
            origin.y: stage.height / 2
            yScale: panelWindow.edge === "top" ? -1 : 1
        }

        ShaderEffect {
            id: wave

            anchors.fill: parent
            visible: panelWindow.presence > 0.003
            fragmentShader: Quickshell.shellPath("assets/shaders/musicvis.frag.qsb")
            opacity: panelWindow.intensity

            property size itemSize: Qt.size(width, height)
            property color lowColor: panelWindow.barColor
            property color highColor: panelWindow.highColor
            property color ghostColor: panelWindow.ghostColor
            property real pulse: panelWindow.beatOn ? panelWindow.pulse : 0
            property real presence: panelWindow.presence
            property real gradient: panelWindow.freqOn ? 1 : 0
            property real glow: 1
            property real style: panelWindow.visStyle === "Neon" ? 1 : panelWindow.visStyle === "LED" ? 2 : panelWindow.visStyle === "Chart" ? 3 : panelWindow.visStyle === "String" ? 4 : 0
            property real mirror: panelWindow.mirrorOn ? 1 : 0
            property real frame: panelWindow.frame ? 1 : 0
            property real depth: panelWindow.depth
            property real outerRadius: 0
            property real bands: Math.max(2, Math.min(256, bandCanvas.values.length))
            property real period: panelWindow.stringGap
            property var bandTex: bandSource

            Behavior on gradient {
                NumberAnimation {
                    duration: 300
                }
            }
        }
    }
}
