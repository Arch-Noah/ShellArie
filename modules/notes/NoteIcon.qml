// Adapté de Nebula (modules/customComponents/MaterialIconSymbol.qml) par iamSt3el,
// https://github.com/iamSt3el/Nebula, sous licence GPL-3.0.
// Icône Material Symbols dimensionnée en pixels.
import QtQuick

Text {
    id: root

    property alias content: root.text
    property real iconSize: 16
    property color customColor: "black"

    color: root.customColor
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
    font.family: "Material Symbols Rounded"
    font.pixelSize: Math.round(root.iconSize)
    font.hintingPreference: Font.PreferVerticalHinting
}
