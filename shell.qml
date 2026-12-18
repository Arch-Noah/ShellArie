import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils
import qs.components
import Caelestia
import Caelestia.Config
import "bar" as Bar
import "components"
import "modules"
import "modules/notification"
import "modules/notifcenter"
import "modules/visualiser"
import "modules/notes"
import "modules/updater"

Scope {
    id: root

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    GSFLoader {}
    ServiceLoader {}
    
    IpcHandler {
        target: "dashboard"
        function toggle(): void {
            const state = ShellState.forActive();
            if (state) state.dashboard = !state.dashboard;
        }
        function showTab(index: int): void {
            const state = ShellState.forActive();
            if (state) {
                state.dashboardTab = index;
                state.dashboard = true;
            }
        }
    }

    IpcHandler {
        target: "wifi"
        function toggle(): void {
            const state = ShellState.forActive();
            if (state) state.wifi = !state.wifi;
        }
    }

    IpcHandler {
        target: "bluetooth"
        function toggle(): void {
            const state = ShellState.forActive();
            if (state) state.bluetooth = !state.bluetooth;
        }
    }

    IpcHandler {
        target: "sound"
        function toggle(): void {
            const state = ShellState.forActive();
            if (state) state.audio = !state.audio;
        }
    }

    IpcHandler {
        target: "battery"
        function toggle(): void {
            const state = ShellState.forActive();
            if (state) state.battery = !state.battery;
        }
    }

    IpcHandler {
        target: "updates"
        function toggle(): void {
            YayUpdate.open = !YayUpdate.open;
        }
        function start(): void {
            YayUpdate.start();
        }
    }

    Bar.BarWindow {
        id: bar
    }

    NotifCenterWindow {}

    IpcHandler {
        target: "notifcenter"
        function toggle(): void {
            const state = ShellState.forActive();
            if (state) state.notifCenter = !state.notifCenter;
        }
    }

    NotificationPopups {
        id: notificationPopups
    }

    Variants {
        model: Quickshell.screens

        MusicVisualiser {
            required property ShellScreen modelData

            screen: modelData
        }
    }

    NotesFonts {}

    EdgeNotes {}

    EdgeUpdater {}
}
