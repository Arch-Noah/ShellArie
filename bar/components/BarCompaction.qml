//! Choisit combien d'éléments masquer dans la barre pour que ses trois groupes ne se chevauchent pas.
//! Niveau 0 à 4 : débit réseau, pourcentages, ressources et Tailscale, lecteur de musique.
import QtQuick

Item {
    id: root

    property real barWidth: 0
    property real leftWidth: 0
    property real centerWidth: 0
    property real rightWidth: 0
    property bool barHovered: false

    property real bandwidthSaving: 0
    property real labelsSaving: 0
    property real extrasSaving: 0
    property real playerSaving: 0

    readonly property int maxLevel: 4
    readonly property real gap: 12
    readonly property real hysteresis: 24
    property int level: 0

    readonly property var savings: [
        { group: "center", width: root.bandwidthSaving },
        { group: "right", width: root.labelsSaving },
        { group: "right", width: root.extrasSaving },
        { group: "center", width: root.playerSaving }
    ]

    onBarWidthChanged: root.schedule()
    onLeftWidthChanged: root.schedule()
    onCenterWidthChanged: root.schedule()
    onRightWidthChanged: root.schedule()
    onBarHoveredChanged: root.schedule()

    /// Relance le calcul après un court délai, pour laisser la barre se stabiliser.
    function schedule() {
        recomputeTimer.restart();
    }

    /// Largeur totale masquée dans un groupe jusqu'au niveau donné inclus.
    function hiddenUpTo(group, lvl) {
        let total = 0;
        for (let i = 0; i < lvl; i++)
            if (root.savings[i].group === group)
                total += root.savings[i].width;
        return total;
    }

    /// Largeurs des groupes central et droit si la barre était au niveau donné.
    function widthsAt(lvl) {
        return {
            center: root.centerWidth + root.hiddenUpTo("center", root.level) - root.hiddenUpTo("center", lvl),
            right: root.rightWidth + root.hiddenUpTo("right", root.level) - root.hiddenUpTo("right", lvl)
        };
    }

    /// Indique si le groupe central, centré, laisse assez de place aux deux côtés au niveau donné.
    function fitsAt(lvl) {
        const w = root.widthsAt(lvl);
        const margin = root.gap + (lvl < root.level ? root.hysteresis : 0);
        const sideRoom = (root.barWidth - w.center) / 2;
        return sideRoom >= Math.max(root.leftWidth, w.right) + margin;
    }

    /// Retient le plus petit niveau où la barre tient, sauf pendant le survol.
    function recompute() {
        if (root.barHovered || root.barWidth <= 0)
            return;
        for (let lvl = 0; lvl < root.maxLevel; lvl++) {
            if (root.fitsAt(lvl)) {
                root.level = lvl;
                return;
            }
        }
        root.level = root.maxLevel;
    }

    Timer {
        id: recomputeTimer
        interval: 150
        onTriggered: root.recompute()
    }
}
