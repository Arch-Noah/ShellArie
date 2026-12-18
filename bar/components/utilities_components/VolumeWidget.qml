import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import "../../../commons"
import qs.utils
import qs.services

Rectangle {
    id: root

    // Masque le pourcentage quand la barre manque de place
    property bool compact: false
    readonly property real labelSaving: labelElement.implicitWidth + layout.spacing
    
    // ScreenState de l'écran : un clic sur le widget ouvre le panneau Son
    property var screenState

    // Valeurs lues directement via PipeWire (singleton Audio) : aucun processus externe
    readonly property int volumePct: Math.round(Audio.volume * 100)
    readonly property bool isMuted: Audio.muted
    readonly property string desc: ((Audio.sink?.name ?? "") + " " + (Audio.sink?.description ?? "")).toLowerCase()
    
    property bool isHovered: ma.containsMouse || volSlider.hovered || volSlider.pressed
    property bool isExpanded: false
    
    // For auto-reveal on volume change
    property int lastPct: volumePct
    
    onVolumePctChanged: {
        if (volumePct !== lastPct) {
            lastPct = volumePct;
            if (!isHovered) {
                isExpanded = true;
                autoHideTimer.restart();
            }
        }
    }
    
    Timer {
        id: autoHideTimer
        interval: 2000
        onTriggered: {
            if (!root.isHovered) root.isExpanded = false;
        }
    }
    
    Timer {
        id: expandTimer
        interval: 500
        running: root.isHovered && !root.isExpanded
        onTriggered: root.isExpanded = true
    }
    
    Timer {
        id: collapseTimer
        interval: 500
        running: !root.isHovered && root.isExpanded && !autoHideTimer.running
        onTriggered: root.isExpanded = false
    }
    
    implicitWidth: layout.implicitWidth + 10
    height: 30
    radius: Styles.pillRadius
    color: root.isHovered ? Styles.background : "transparent"
    
    scale: ma.pressed ? 0.95 : (root.isHovered ? 1.02 : 1.0)
    property int offsetY: ma.pressed ? 0 : (root.isHovered ? -2 : 0)
    transform: Translate { y: root.offsetY }
    
    Behavior on color { ColorAnimation { duration: 200 } }
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on offsetY { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    RowLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 5
        
        Text {
            id: iconElement
            text: {
                if (root.desc.indexOf("headphone") !== -1 || root.desc.indexOf("casque") !== -1) {
                    return "󰋋";
                }
                return root.isMuted || root.volumePct === 0 ? "󰝟" : "󰕾";
            }
            color: Styles.foreground
            font.pixelSize: 17
            Layout.alignment: Qt.AlignVCenter
        }
        
        Text {
            id: labelElement
            visible: !root.compact
            text: root.volumePct + "%"
            color: Styles.foreground
            font.pixelSize: 13
            font.bold: true
            Layout.alignment: Qt.AlignVCenter
        }
        
        Item {
            id: sliderContainer
            Layout.preferredWidth: root.isExpanded ? 75 : 0
            Layout.fillHeight: true
            clip: true
            
            Behavior on Layout.preferredWidth {
                NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
            }
            
            RowLayout {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                
                Slider {
                    id: volSlider
                    Layout.preferredWidth: 70
                    from: 0
                    to: 100
                    value: root.volumePct
                    
                    onMoved: Audio.setVolume(value / 100)
                    
                    background: Rectangle {
                        x: volSlider.leftPadding
                        y: volSlider.topPadding + volSlider.availableHeight / 2 - height / 2
                        implicitWidth: 70
                        implicitHeight: 10
                        width: volSlider.availableWidth
                        height: implicitHeight
                        radius: 2
                        color: Styles.backgroundTransparent

                        Rectangle {
                            width: volSlider.visualPosition * parent.width
                            height: parent.height
                            color: Styles.secondary
                            radius: 2
                        }
                    }
                    
                    handle: Item {
                        x: volSlider.leftPadding + volSlider.visualPosition * (volSlider.availableWidth - width)
                        y: volSlider.topPadding + volSlider.availableHeight / 2 - height / 2
                        width: 0
                        height: 0
                    }
                    
                    visible: root.isExpanded || opacity > 0
                    opacity: root.isExpanded ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
            }
        }
    }
    
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        // Le curseur (au-dessus, z plus haut) garde ses propres appuis ; ici seul le clic compte
        onClicked: {
            if (root.screenState)
                root.screenState.audio = !root.screenState.audio;
        }
        onWheel: event => {
            if (event.angleDelta.y > 0)
                Audio.incrementVolume();
            else if (event.angleDelta.y < 0)
                Audio.decrementVolume();
            event.accepted = true;
        }
        z: -1
    }
}
