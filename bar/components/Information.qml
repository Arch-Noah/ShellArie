import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import "../../commons"
import "informations_components"

RowLayout {
    id: informationLayout
    spacing: 8

    // Niveau de compaction de la barre (voir BarCompaction.qml)
    property int compactLevel: 0
    readonly property real bandwidthSaving: bandwidthWidget.width + spacing
    readonly property real playerSaving: mprisWidget.activePlayer !== null ? mprisWidget.implicitWidth + spacing : 0

    // MPRIS
    MprisWidget {
        id: mprisWidget
        visible: activePlayer !== null && informationLayout.compactLevel < 4
        Layout.alignment: Qt.AlignVCenter
    }

    // Clock
    ClockWidget {
        id: clockWidget
        Layout.alignment: Qt.AlignVCenter
    }
    // Bandwidth
    BandwidthWidget {
        id: bandwidthWidget
        visible: informationLayout.compactLevel < 1
        Layout.alignment: Qt.AlignVCenter
    }
}
