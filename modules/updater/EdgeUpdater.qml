import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components.panel
import qs.components.controls
import "../../commons"
import "../notes"

Scope {
    id: root

    PanelWindow {
        id: win
        screen: StickyNotes.screen
        visible: !!screen
        anchors { top: true; bottom: true; right: true }
        implicitWidth: 430
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "shellarie:updater"
        WlrLayershell.keyboardFocus: YayUpdate.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        property bool previewShown: false
        property string shownOverlay: ""
        property string animOverlay: ""
        property bool overlayBusy: false
        readonly property string wantedOverlay: YayUpdate.open ? "panel" : (previewShown ? "preview" : "")

        mask: Region {
            Region { item: edgeHandle }
            Region { item: win.shownOverlay === "preview" || win.animOverlay === "preview" ? preview : emptyRegion }
            Region { item: win.shownOverlay === "panel" || win.animOverlay === "panel" ? panel : emptyRegion }
        }
        Item { id: emptyRegion; width: 0; height: 0 }

        Timer {
            id: previewDelay
            interval: 160
            onTriggered: if (handleHover.hovered && !YayUpdate.open) win.previewShown = true
        }

        Timer {
            id: previewHide
            interval: 180
            onTriggered: if (!handleHover.hovered && !previewHover.hovered) win.previewShown = false
        }

        Rectangle {
            id: edgeHandle
            readonly property bool hot: handleHover.hovered || previewHover.hovered || YayUpdate.open
            width: hot ? 16 : 10
            height: 46
            anchors.right: parent.right
            y: Math.max(52, Math.min(win.height - height - 12,
                StickyNotes.anchorAt === "bottom" ? win.height - StickyNotes.offset - height
                : StickyNotes.anchorAt === "middle" ? (win.height - height) / 2
                : StickyNotes.offset))
            topLeftRadius: 8
            bottomLeftRadius: 8
            topRightRadius: 0
            bottomRightRadius: 0
            color: Styles.mixAlpha(Styles.background, 0.90)
            antialiasing: true
            layer.enabled: hot
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Qt.rgba(0, 0, 0, 0.35)
                shadowBlur: 0.6
                shadowHorizontalOffset: -2
                autoPaddingEnabled: true
            }
            Behavior on width { SpatialAnim { speed: "fast" } }

            Rectangle {
                width: 2
                height: parent.height - 16
                radius: 1
                x: 3
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.alpha(Styles.foreground, 0.18)
                visible: edgeHandle.hot
            }

            Rectangle {
                width: 4
                height: 4
                radius: 2
                x: 3
                y: parent.height - 9
                color: Styles.foreground
                visible: !edgeHandle.hot && YayUpdate.running
                opacity: 0.6
            }

            TapHandler { onTapped: YayUpdate.open = !YayUpdate.open }
            HoverHandler {
                id: handleHover
                onHoveredChanged: {
                    if (hovered) {
                        previewHide.stop();
                        if (!YayUpdate.open)
                            previewDelay.restart();
                    } else {
                        previewDelay.stop();
                        if (!YayUpdate.open)
                            previewHide.restart();
                    }
                }
            }
        }

        Rectangle {
            id: preview
            readonly property real targetY: edgeHandle.y + edgeHandle.height / 2 - height / 2
            width: 280
            height: 108
            // Même retrait que les cartes des notes : edgeW 20 + gap 12.
            x: win.width - width - 32
            y: Math.max(12, Math.min(win.height - height - 12, targetY))
            radius: 20
            color: Styles.mixAlpha(Styles.background, 0.90)
            opacity: 0
            visible: win.shownOverlay === "preview" || win.animOverlay === "preview"

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 7
                Row {
                    width: parent.width
                    spacing: 8
                    Text {
                        text: "system_update"
                        color: Styles.foreground
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 17
                    }
                    Text {
                        width: parent.width - 32
                        text: YayUpdate.running ? YayUpdate.stage : YayUpdate.status === "success" ? "Mise à jour terminée" : YayUpdate.status === "failed" ? "Échec de la mise à jour" : "Mises à jour système"
                        color: Styles.foreground
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                PanelText {
                    width: parent.width
                    text: YayUpdate.lastOutput || "Survoler pour l’aperçu · cliquer pour ouvrir"
                    color: Qt.alpha(Styles.foreground, 0.72)
                    size: 8.5
                    elide: Text.ElideRight
                }
                StyledProgressBar {
                    width: parent.width
                    indeterminate: YayUpdate.running && YayUpdate.totalSteps === 0
                    value: YayUpdate.progress < 0 ? 0 : YayUpdate.progress
                }
            }

            HoverHandler {
                id: previewHover
                onHoveredChanged: {
                    if (hovered)
                        previewHide.stop();
                    else if (!handleHover.hovered)
                        previewHide.restart();
                }
            }
            TapHandler {
                onTapped: {
                    previewHide.stop();
                    win.previewShown = false;
                    YayUpdate.open = true;
                }
            }
        }

        Item {
            id: panel
            readonly property real targetY: edgeHandle.y + edgeHandle.height / 2 - height / 2
            width: 390
            height: Math.min(content.implicitHeight + 24, win.height - 80)
            // La carte reste séparée de l'onglet, comme NoteCard dans EdgeNotes.
            x: win.width - width - 32
            y: Math.max(76, Math.min(win.height - height - 12, targetY))
            opacity: 0
            visible: win.shownOverlay === "panel" || win.animOverlay === "panel"

            Rectangle {
                anchors.fill: parent
                radius: 22
                color: Styles.mixAlpha(Styles.background, 0.90)
            }
            Content {
                id: content
                width: parent.width - 16
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Connections {
            target: YayUpdate
            function onOpenChanged() {
                if (YayUpdate.open) {
                    previewDelay.stop();
                    previewHide.stop();
                    win.previewShown = false;
                } else if (handleHover.hovered) {
                    previewDelay.restart();
                }
                Qt.callLater(win.syncOverlay);
            }
        }

        onPreviewShownChanged: Qt.callLater(win.syncOverlay)

        function overlayItem(name) {
            return name === "panel" ? panel : preview;
        }

        function syncOverlay() {
            if (win.overlayBusy || win.shownOverlay === win.wantedOverlay)
                return;
            if (win.shownOverlay !== "") {
                win.closeOverlay(win.shownOverlay);
                return;
            }
            if (win.wantedOverlay !== "")
                win.openOverlay(win.wantedOverlay);
        }

        function openOverlay(name) {
            win.overlayBusy = true;
            win.shownOverlay = name;
            win.animOverlay = name;
            const card = win.overlayItem(name);
            card.opacity = 0;
            goo.target = card;
            goo.gp = 0;
            goo.opacity = 1;
            goo.visible = true;
            gooOpen.card = card;
            gooOpen.dur = name === "panel" ? 520 : 420;
            gooOpen.restart();
        }

        function closeOverlay(name) {
            win.overlayBusy = true;
            win.animOverlay = name;
            const card = win.overlayItem(name);
            goo.target = card;
            goo.gp = 1;
            goo.opacity = 1;
            goo.visible = true;
            card.opacity = 0;
            gooClose.card = card;
            gooClose.overlayName = name;
            gooClose.dur = name === "panel" ? 400 : 320;
            gooClose.restart();
        }

        function finishOverlayAnimation() {
            goo.visible = false;
            win.animOverlay = "";
            win.overlayBusy = false;
            Qt.callLater(win.syncOverlay);
        }

        ShaderEffect {
            id: goo
            property Item target: null
            property real gp: 0
            readonly property real tx: target ? target.x : 0
            readonly property real ty: target ? target.y : 0
            readonly property real tw: target ? target.width : 0
            readonly property real th: target ? target.height : 0
            readonly property real s1: Math.min(1, gp / 0.45)
            readonly property real s2: Math.max(0, (gp - 0.45) / 0.55)
            readonly property real chipY: edgeHandle.y
            readonly property real sx: win.width - 22
            readonly property real mw: tw * 0.8
            readonly property real mh: th * 0.76
            readonly property real mx: tx + 18
            readonly property real my: ty + th * 0.12
            readonly property bool early: gp < 0.45
            readonly property real bx: early ? sx + (mx - sx) * s1 : mx + (tx - mx) * s2
            readonly property real by: early ? chipY + 4 + (my - chipY - 4) * s1 : my + (ty - my) * s2
            readonly property real bw: early ? 26 + (mw - 26) * s1 : mw + (tw - mw) * s2
            readonly property real bh: early ? edgeHandle.height - 8 + (mh - edgeHandle.height + 8) * s1 : mh + (th - mh) * s2
            readonly property real nubW: gp < 0.3 ? 16 + 30 * gp / 0.3 : 46 - 30 * (gp - 0.3) / 0.7
            readonly property vector2d itemSize: Qt.vector2d(width, height)
            readonly property vector4d nub: Qt.vector4d(win.width - nubW, chipY, nubW + 20, edgeHandle.height)
            readonly property vector4d blob: Qt.vector4d(bx, by, bw, bh)
            readonly property color color: Styles.mixAlpha(Styles.background, 0.90)
            readonly property real nubR: 8
            readonly property real blobR: early ? 14 + 26 * s1 : 40 - 20 * s2
            readonly property real k: 14

            anchors.fill: parent
            z: 3
            visible: false
            fragmentShader: Quickshell.shellPath("assets/shaders/notegoo.frag.qsb")
        }

        SequentialAnimation {
            id: gooOpen
            property Item card: null
            property int dur: 420
            NumberAnimation {
                target: goo
                property: "gp"
                from: 0
                to: 1
                duration: gooOpen.dur
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.25, 0.9, 0.3, 1, 1, 1]
            }
            ScriptAction {
                script: {
                    goo.visible = false;
                    gooOpen.card.opacity = 1;
                    win.finishOverlayAnimation();
                }
            }
        }

        SequentialAnimation {
            id: gooClose
            property Item card: null
            property string overlayName: ""
            property int dur: 320
            NumberAnimation {
                target: goo
                property: "gp"
                from: 1
                to: 0
                duration: gooClose.dur
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.6, 0, 0.85, 0.4, 1, 1]
            }
            ScriptAction {
                script: {
                    win.shownOverlay = "";
                    win.finishOverlayAnimation();
                }
            }
        }
    }
}
