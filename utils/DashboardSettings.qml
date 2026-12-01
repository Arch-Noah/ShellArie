pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    FileView {
        id: configFile

        path: Quickshell.shellPath("dashboard.conf")
        blockLoading: true
        watchChanges: true
    }

    readonly property var settings: {
        const result = {
            dashboard: true,
            media: true,
            performance: true,
            weather: true
        };

        const lines = configFile.text().split(/\r?\n/);
        for (const line of lines) {
            const match = line.match(/^\s*(dashboard|media|performance|weather)\s*=\s*(true|false)\s*(?:#.*)?$/i);
            if (match)
                result[match[1].toLowerCase()] = match[2].toLowerCase() === "true";
        }

        if (!result.dashboard && !result.media && !result.performance && !result.weather)
            result.dashboard = true;

        return result;
    }

    readonly property bool showDashboard: settings.dashboard
    readonly property bool showMedia: settings.media
    readonly property bool showPerformance: settings.performance
    readonly property bool showWeather: settings.weather
}
