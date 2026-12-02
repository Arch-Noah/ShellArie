import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import qs.services
import "../modules/dashboard" as Dashboard
import "../modules/wifi" as Wifi
import "../modules/bluetooth" as Bt
import "../modules/sound" as Snd
import "../modules/battery" as Bat
import "../commons"
import "components"

Scope {
    id: root

    property bool isBarLocked: true
    // Seconde barre (icônes des applications) : masquée par défaut, bascule via
    // `qs ipc call taskbar toggle`, et affichée automatiquement tant que rofi ou wofi est ouvert.
    property bool taskbarEnabled: false
    property bool rofiOpen: false

    Connections {
        target: Hyprland
        // rofi / wofi sont des layer-surfaces (namespace "rofi" / "wofi") : openlayer/closelayer
        function onRawEvent(event) {
            if (event.data !== "rofi" && event.data !== "wofi")
                return;
            if (event.name === "openlayer")
                root.rofiOpen = true;
            else if (event.name === "closelayer")
                root.rofiOpen = false;
        }
    }

    IpcHandler {
        target: "taskbar"
        function toggle(): void {
            root.taskbarEnabled = !root.taskbarEnabled;
        }
        // Épingle / désépingle une application : qs ipc call taskbar togglePin <appId>
        function togglePin(appId: string): void {
            TaskbarPins.toggle(appId);
        }
    }

    Instantiator {
        model: Quickshell.screens
        delegate: Scope {
            id: screenScope
            property bool isBarHovered: false
            property bool isBarVisible: root.isBarLocked || screenScope.isBarHovered

            // BarHover: Invisible overlay at the top to detect mouse enter when unlocked
            PanelWindow {
                id: hoverTrigger
                screen: modelData
                visible: !root.isBarLocked
                color: "transparent"
                
                anchors {
                    top: true
                    left: true
                    right: true
                }
                
                implicitHeight: 5
                exclusiveZone: 0
                
                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 0.01) // minimal opacity to catch mouse
                    
                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered && !root.isBarLocked) {
                                screenScope.isBarHovered = true;
                            }
                        }
                    }
                }
            }

            PanelWindow {
                id: barWindow
                screen: modelData
                color: "transparent"
                visible: screenScope.isBarVisible

                anchors {
                    top: true
                    left: true
                    right: true
                }

                margins {
                    top: Styles.globalMargin
                    left: Styles.globalMargin
                    right: Styles.globalMargin
                }

                implicitHeight: Math.max(dashWrapper.implicitHeight + 60, wifiWrapper.implicitHeight + 60, btWrapper.implicitHeight + 60, sndWrapper.implicitHeight + 60, batWrapper.implicitHeight + 60, 850)
                
                exclusiveZone: screenScope.isBarVisible ? 40 : 0

                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

                mask: inputMask
                Region {
                    id: inputMask
                    x: 0; y: 0
                    width: barWindow.width
                    height: (dashWrapper.visible || wifiWrapper.visible || btWrapper.visible || sndWrapper.visible || batWrapper.visible)
                        ? (barRect.height + 10 + Math.max(dashWrapper.visible ? dashWrapper.implicitHeight : 0,
                                                          wifiWrapper.visible ? wifiWrapper.implicitHeight : 0,
                                                          btWrapper.visible ? btWrapper.implicitHeight : 0,
                                                          sndWrapper.visible ? sndWrapper.implicitHeight : 0,
                                                          batWrapper.visible ? batWrapper.implicitHeight : 0))
                        : barRect.height
                    // Zone cliquable de la seconde barre (union avec le rectangle ci-dessus)
                    regions: [
                        Region {
                            x: taskbar.x
                            y: taskbar.y
                            width: taskbar.width
                            height: taskbar.height
                        }
                    ]
                }

                HyprlandFocusGrab {
                    active: dashWrapper.shouldBeActive || wifiWrapper.shouldBeActive || btWrapper.shouldBeActive || sndWrapper.shouldBeActive || batWrapper.shouldBeActive
                    windows: [barWindow]
                    onCleared: {
                        dashWrapper.screenState.dashboard = false;
                        wifiWrapper.screenState.wifi = false;
                        btWrapper.screenState.bluetooth = false;
                        sndWrapper.screenState.audio = false;
                        batWrapper.screenState.battery = false;
                    }
                }

                Item {
                    anchors.fill: parent

                    Dashboard.Wrapper {
                        id: dashWrapper
                        screenState: ShellState.forScreen(modelData)
                        anchors.top: barRect.bottom
                        // No anchors.topMargin here because Wrapper.qml defines its own animated anchors.topMargin!
                        anchors.horizontalCenter: parent.horizontalCenter
                        z: -1 // Behind the bar
                    }

                    Wifi.Wrapper {
                        id: wifiWrapper
                        screenState: ShellState.forScreen(modelData)
                        anchors.top: barRect.bottom
                        anchors.right: parent.right
                        z: -1 // Derrière la barre, comme le dashboard
                    }

                    Bt.Wrapper {
                        id: btWrapper
                        screenState: ShellState.forScreen(modelData)
                        anchors.top: barRect.bottom
                        anchors.right: parent.right
                        z: -1 // Derrière la barre, comme le dashboard
                    }

                    Snd.Wrapper {
                        id: sndWrapper
                        screenState: ShellState.forScreen(modelData)
                        anchors.top: barRect.bottom
                        anchors.right: parent.right
                        z: -1 // Derrière la barre, comme le dashboard
                    }

                    Bat.Wrapper {
                        id: batWrapper
                        screenState: ShellState.forScreen(modelData)
                        anchors.top: barRect.bottom
                        anchors.right: parent.right
                        z: -1 // Derrière la barre, comme le dashboard
                    }

                    Taskbar {
                        id: taskbar
                        screen: modelData
                        barHeight: barRect.height
                        suppressed: dashWrapper.visible || wifiWrapper.visible || btWrapper.visible || sndWrapper.visible || batWrapper.visible
                        forceShow: root.taskbarEnabled || root.rofiOpen
                        anchors.top: barRect.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        z: -1 // Derrière la barre, comme le dashboard
                    }

                    Rectangle {
                        id: barRect
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 40
                        color: "transparent"
                        radius: Styles.borderRadius
                        
                        HoverHandler {
                            id: barHover
                            onHoveredChanged: {
                                if (!hovered && !root.isBarLocked) {
                                    screenScope.isBarHovered = false;
                                }
                            }
                        }

                        // Masque des éléments quand les trois groupes ne tiennent plus sur la largeur
                        BarCompaction {
                            id: compaction
                            barWidth: barRect.width - 10
                            leftWidth: workspacesGroup.implicitWidth
                            centerWidth: informationGroup.implicitWidth
                            rightWidth: utilitiesGroup.implicitWidth
                            barHovered: barHover.hovered
                            bandwidthSaving: informationGroup.bandwidthSaving
                            labelsSaving: utilitiesGroup.labelsSaving
                            extrasSaving: utilitiesGroup.extrasSaving
                            playerSaving: informationGroup.playerSaving
                        }

                        // The main inner box matching `.bar.full`
                        Rectangle {
                            anchors.fill: parent
                            color: Styles.mixAlpha(Styles.background, 0.90)
                            radius: Styles.borderRadius

                            RowLayout {
                            anchors.fill: parent
                            anchors.margins: 5
                            spacing: 0

                            Item {
                                Layout.fillWidth: true
                                Workspaces {
                                    id: workspacesGroup
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    targetMonitorName: modelData.name
                                    isBarLocked: root.isBarLocked
                                    onToggleLockRequested: root.isBarLocked = !root.isBarLocked
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Information {
                                    id: informationGroup
                                    anchors.centerIn: parent
                                    compactLevel: compaction.level
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Utilities {
                                    id: utilitiesGroup
                                    compactLevel: compaction.level
                                    screenState: ShellState.forScreen(modelData)
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
    }
