pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.filedialog
import qs.utils
import "../../commons"

Item {
    id: root

    required property ScreenState screenState
    readonly property FileDialog facePicker: FileDialog {
        title: qsTr("Select a profile picture")
        filterLabel: qsTr("Image files")
        filters: Images.validImageExtensions
        onAccepted: path => {
            if (CUtils.copyFile(Qt.resolvedUrl(path), Qt.resolvedUrl(`${Paths.home}/.face`)))
                Quickshell.execDetached(["notify-send", "-a", "caelestia-shell", "-u", "low", "-h", `STRING:image-path:${path}`, "Profile picture changed", `Profile picture changed to ${Paths.shortenHome(path)}`]);
            else
                Quickshell.execDetached(["notify-send", "-a", "caelestia-shell", "-u", "critical", "Unable to change profile picture", `Failed to change profile picture to ${Paths.shortenHome(path)}`]);
        }
    }

    readonly property real nonAnimHeight: (content.item as Content)?.nonAnimHeight ?? 0
    readonly property bool shouldBeActive: (screenState?.dashboard ?? false) && Config.dashboard.enabled
    readonly property real dashboardScale: 0.85
    property real offsetScale: shouldBeActive ? 0 : 1

    visible: offsetScale < 1 || height > 0
    property int overlapAmount: 0 
    property int topPadding: 0
    property int notchRadius: 60

    // Root must be wide enough to include the notches so clip: true doesn't chop them off horizontally
    implicitWidth: ((content.implicitWidth || 854) + notchRadius * 2) * dashboardScale
    
    // Animate the height of the wrapper
    height: implicitHeight * (1 - offsetScale)
    implicitHeight: (content.implicitHeight ? content.implicitHeight + overlapAmount + topPadding : 800) * dashboardScale
    
    // We don't strictly need clip anymore since it scales from the top, but keeping it is safe
    clip: true

    Behavior on offsetScale {
        Anim { type: Anim.SlowSpatial }
    }

    // Container for the dashboard
    Item {
        width: parent.width
        height: root.implicitHeight / root.dashboardScale
        anchors.top: parent.top // Anchor to TOP so it expands downwards
        
        opacity: 1 - root.offsetScale

        // The actual dashboard content centered
        Item {
            id: innerContent
            width: content.implicitWidth || 854
            height: parent.height
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top

            // Squish the widget vertically!
            transform: Scale {
                xScale: root.dashboardScale
                yScale: root.dashboardScale * (1 - root.offsetScale)
                origin.x: innerContent.width / 2
                origin.y: 0 // Scale from the top edge
            }

            // Fond d'un seul tenant (corps + raccords concaves avec la barre) : pas de couture entre morceaux semi-transparents
            Shape {
                id: panelShape
                z: -1
                preferredRendererType: Shape.CurveRenderer

                readonly property real cornerRadius: Styles.borderRadius * 1.5
                readonly property real w: innerContent.width
                readonly property real h: innerContent.height

                ShapePath {
                    fillColor: Styles.mixAlpha(Styles.background, 0.90)
                    strokeWidth: -1

                    startX: -root.notchRadius
                    startY: 0
                    PathArc {
                        x: 0
                        y: root.notchRadius
                        radiusX: root.notchRadius
                        radiusY: root.notchRadius
                        direction: PathArc.Clockwise
                    }
                    PathLine { x: 0; y: panelShape.h - panelShape.cornerRadius }
                    PathArc {
                        x: panelShape.cornerRadius
                        y: panelShape.h
                        radiusX: panelShape.cornerRadius
                        radiusY: panelShape.cornerRadius
                        direction: PathArc.Counterclockwise
                    }
                    PathLine { x: panelShape.w - panelShape.cornerRadius; y: panelShape.h }
                    PathArc {
                        x: panelShape.w
                        y: panelShape.h - panelShape.cornerRadius
                        radiusX: panelShape.cornerRadius
                        radiusY: panelShape.cornerRadius
                        direction: PathArc.Counterclockwise
                    }
                    PathLine { x: panelShape.w; y: root.notchRadius }
                    PathArc {
                        x: panelShape.w + root.notchRadius
                        y: 0
                        radiusX: root.notchRadius
                        radiusY: root.notchRadius
                        direction: PathArc.Clockwise
                    }
                    PathLine { x: -root.notchRadius; y: 0 }
                }
            }

            Loader {
                id: content
                anchors.fill: parent
                active: root.shouldBeActive

                sourceComponent: Content {
                    screenState: root.screenState
                    facePicker: root.facePicker
                }
            }
        }
    }
}
