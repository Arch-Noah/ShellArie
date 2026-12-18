pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components.panel
import qs.components.controls
import qs.services

Item {
    id: root

    readonly property string stateLabel: YayUpdate.running ? YayUpdate.stage
        : YayUpdate.status === "success" ? "Mise à jour terminée"
        : YayUpdate.status === "failed" ? "Échec de la mise à jour"
        : YayUpdate.status === "cancelled" ? "Mise à jour interrompue"
        : "Prêt à vérifier les mises à jour"

    implicitWidth: 360
    implicitHeight: column.implicitHeight + 24

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            PanelIcon { text: "system_update"; size: 19 }
            PanelText { text: "Mises à jour système"; size: 12; weight: Font.Medium; Layout.fillWidth: true }
            PanelIcon {
                text: YayUpdate.running ? "sync" : YayUpdate.status === "success" ? "check_circle" : "terminal"
                size: 17
                RotationAnimation on rotation { running: YayUpdate.running; from: 0; to: 360; duration: 1400; loops: Animation.Infinite }
            }
        }

        PanelCard {
            Layout.fillWidth: true
            padding: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 7
                RowLayout {
                    Layout.fillWidth: true
                    PanelText { text: root.stateLabel; size: 10; weight: Font.Medium; Layout.fillWidth: true; elide: Text.ElideRight }
                    PanelText {
                        visible: YayUpdate.totalSteps > 0
                        text: YayUpdate.step + " / " + YayUpdate.totalSteps
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
                StyledProgressBar {
                    Layout.fillWidth: true
                    indeterminate: YayUpdate.running && YayUpdate.totalSteps === 0
                    value: YayUpdate.progress < 0 ? 0 : YayUpdate.progress
                }
                PanelText {
                    visible: YayUpdate.lastOutput !== ""
                    text: YayUpdate.lastOutput
                    color: Colours.palette.m3onSurfaceVariant
                    size: 8.5
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideLeft
                }
            }
        }

        PanelCard {
            visible: YayUpdate.waitingForConfirmation
            Layout.fillWidth: true
            padding: 9
            ColumnLayout {
                Layout.fillWidth: true
                PanelText { text: YayUpdate.prompt; size: 9; Layout.fillWidth: true; wrapMode: Text.Wrap }
                RowLayout {
                    visible: YayUpdate.waitingForPassword
                    Layout.fillWidth: true
                    StyledTextField {
                        id: sudoPassword
                        Layout.fillWidth: true
                        implicitHeight: 38
                        placeholderText: "Mot de passe sudo"
                        echoMode: TextInput.Password
                        onAccepted: {
                            YayUpdate.answerPassword(text);
                            text = "";
                        }
                    }
                    PanelButton {
                        text: "Envoyer"
                        filled: true
                        onClicked: {
                            YayUpdate.answerPassword(sudoPassword.text);
                            sudoPassword.text = "";
                        }
                    }
                }
                RowLayout {
                    visible: !YayUpdate.waitingForPassword
                    Layout.alignment: Qt.AlignRight
                    PanelButton { text: "Non"; onClicked: YayUpdate.answer(false) }
                    PanelButton { text: "Oui"; filled: true; onClicked: YayUpdate.answer(true) }
                }
            }
        }

        PanelCard {
            visible: YayUpdate.log.length > 0
            Layout.fillWidth: true
            padding: 9
            implicitHeight: Math.min(logColumn.implicitHeight + 18, 140)
            Flickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: logColumn.implicitHeight
                clip: true
                Column {
                    id: logColumn
                    width: parent.width
                    spacing: 2
                    Repeater {
                        model: YayUpdate.log.slice(-7)
                        PanelText {
                            required property string modelData
                            width: parent.width
                            text: modelData
                            size: 8
                            color: Colours.palette.m3onSurfaceVariant
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            PanelButton {
                visible: !YayUpdate.running
                text: YayUpdate.status === "idle" || YayUpdate.status === "failed" || YayUpdate.status === "cancelled" ? "Vérifier et mettre à jour" : "Relancer"
                icon: "system_update_alt"
                filled: true
                onClicked: YayUpdate.start()
            }
            PanelButton {
                visible: YayUpdate.running && !YayUpdate.waitingForConfirmation
                text: "Interrompre"
                icon: "close"
                onClicked: YayUpdate.cancel()
            }
        }
    }
}
