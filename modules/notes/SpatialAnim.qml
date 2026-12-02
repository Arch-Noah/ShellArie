// Adapté de Nebula (modules/customComponents/SpatialAnim.qml + M3Motion, schéma « expressive »)
// par iamSt3el, https://github.com/iamSt3el/Nebula, sous licence GPL-3.0.
import QtQuick

NumberAnimation {
    // speed : "fast" ou "default"
    property string speed: "default"

    duration: speed === "fast" ? 350 : 500
    easing.type: Easing.BezierSpline
    easing.bezierCurve: speed === "fast" ? [0.42, 1.67, 0.21, 0.90, 1, 1] : [0.38, 1.21, 0.22, 1.00, 1, 1]
}
