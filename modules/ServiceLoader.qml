import QtQuick
import Quickshell
import Caelestia.Config
import qs.utils
import qs.services

Scope {
    Component.onCompleted: {
        // Force certain singletons to load on shell init instead of lazily

        GameMode;
        Notifs;
        Players;
        YayUpdate;

        if (GlobalConfig.utilities.vpn.enabled)
            VPN;
    }

    Timer {
        interval: 2000
        running: DashboardSettings.showWeather
        repeat: false
        onTriggered: Weather.reload()
    }
}
