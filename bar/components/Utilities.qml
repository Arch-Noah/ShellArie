import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import "../../commons"
import "utilities_components"
import qs.utils
import qs.services

RowLayout {
    id: utilitiesLayout
    spacing: 0

    property var screenState
    // Niveau de compaction de la barre (voir BarCompaction.qml)
    property int compactLevel: 0
    readonly property real labelsSaving: batteryWidget.labelSaving + volumeWidget.labelSaving + brightnessWidget.labelSaving
    readonly property real extrasSaving: resourceWidget.implicitWidth + tailscaleWidget.implicitWidth

    Rectangle {
        id: systemTrayGroup
        implicitWidth: innerLayout.implicitWidth
        height: 30
        radius: Styles.borderRadius
        color: Styles.backgroundTransparent
        
        RowLayout {
            id: innerLayout
            anchors.fill: parent
            spacing: 0
            
            HypridleWidget {}

            CustomRevealer {
                id: bellRevealer
                readonly property int count: Notifs.notClosed.length
                iconText: Notifs.dnd ? "󰂛" : (count > 0 ? "󱅫" : "󰂚")
                labelText: Notifs.dnd ? qsTr("Ne pas déranger") : (count > 0 ? count + (count > 1 ? " notifications" : " notification") : qsTr("Aucune notification"))
                onClicked: {
                    const st = utilitiesLayout.screenState;
                    if (!st)
                        return;
                    // Le clic sur la cloche vide d'abord le focus grab (qui ferme le centre) : pas de réouverture
                    if (!st.notifCenter && Date.now() - st.notifCenterClosedAt < 300)
                        return;
                    st.notifCenter = !st.notifCenter;
                }
            }

            CustomRevealer {
                id: wifiRevealer
                
                // Piloté par Nmcli (événementiel via `nmcli monitor`), plus de polling
                readonly property string ssidText: Nmcli.active ? Nmcli.active.ssid : "Disconnected"
                readonly property int signalStrength: Nmcli.active ? Nmcli.active.strength : 0
                
                iconText: {
                    if (ssidText === "Disconnected") return "󰤮";
                    if (!Nmcli.hasInternet && Nmcli.connectivity !== "unknown") return "󰤫";
                    if (signalStrength > 80) return "󰤨";
                    if (signalStrength > 60) return "󰤥";
                    if (signalStrength > 40) return "󰤢";
                    if (signalStrength > 20) return "󰤟";
                    return "󰤮";
                }
                
                labelText: ssidText
                onClicked: {
                    if (utilitiesLayout.screenState)
                        utilitiesLayout.screenState.wifi = !utilitiesLayout.screenState.wifi;
                }
            }

            CustomRevealer {
                id: btRevealer
                iconText: btText === "Off" || btText === "Disconnected" ? "󰂲" : "󰂱"
                labelText: btText === "Off" ? "Bluetooth Off" : btText
                onClicked: {
                    if (utilitiesLayout.screenState)
                        utilitiesLayout.screenState.bluetooth = !utilitiesLayout.screenState.bluetooth;
                }
                
                readonly property var btAdapter: Bluetooth.defaultAdapter
                readonly property var btDevice: Bluetooth.devices.values.find(d => d.connected) ?? null
                readonly property string btText: {
                    if (!btAdapter || !btAdapter.enabled) return "Off";
                    if (!btDevice) return "Disconnected";
                    return btDevice.batteryAvailable ? `${btDevice.name} (${Math.round(btDevice.battery * 100)}%)` : btDevice.name;
                }
            }

            CustomRevealer {
                id: ethRevealer
                iconText: ethText === "Disconnected" ? "󰈂" : "󰈁"
                labelText: ethText
                visible: ethText !== "Disconnected"
                
                readonly property string ethText: {
                    const dev = Nmcli.activeEthernet;
                    if (!dev) return "Disconnected";
                    return dev.speed ? `Ethernet ${dev.speed}` : "Ethernet";
                }
            }
            
            BatteryWidget {
                id: batteryWidget
                screenState: utilitiesLayout.screenState
                compact: utilitiesLayout.compactLevel >= 2
            }
            
            VolumeWidget {
                id: volumeWidget
                screenState: utilitiesLayout.screenState
                compact: utilitiesLayout.compactLevel >= 2
            }
            
            BrightnessWidget {
                id: brightnessWidget
                compact: utilitiesLayout.compactLevel >= 2
            }
            
            ResourceMonitorWidget {
                id: resourceWidget
                visible: utilitiesLayout.compactLevel < 3
            }
            
            TailscaleWidget {
                id: tailscaleWidget
                visible: utilitiesLayout.compactLevel < 3
            }
        }
    }
}
