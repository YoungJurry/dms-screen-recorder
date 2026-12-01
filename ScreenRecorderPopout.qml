import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins
import qs.DCommon.Widgets
import "./services" as Services

PopoutComponent {
    id: root

    headerText: "Screen Recorder"
    detailsText: statusDetails()
    showCloseButton: true

    readonly property var recorder: Services.RecorderService
    property int maxContentHeight: 560

    Component.onCompleted: recorder.refreshCapabilities()

    function statusDetails() {
        if (recorder.status === "recording")
            return "Recording " + recorder.selectedOutput + " · " + recorder.formattedElapsed;
        if (recorder.status === "countdown")
            return "Recording starts in " + recorder.countdownRemaining + " seconds";
        if (recorder.status === "preparing")
            return "Preparing output and audio";
        if (recorder.status === "stopping")
            return "Finalizing recording";
        if (recorder.status === "error")
            return "Action required";
        if (!recorder.backendAvailable)
            return "GPU Screen Recorder is unavailable";
        return "Select one monitor and start recording";
    }

    function qualityLabel() {
        const labels = {
            "medium": "Medium",
            "high": "High",
            "very_high": "Very High",
            "ultra": "Ultra"
        };
        return labels[recorder.quality] || recorder.quality;
    }

    function resolutionLabel() {
        if (recorder.resolution === "native")
            return "Native";
        return recorder.resolution.toUpperCase();
    }

    function audioLabel() {
        if (recorder.recordSystemAudio && recorder.recordMicrophone)
            return "System + microphone (mixed)";
        if (recorder.recordSystemAudio)
            return "System audio";
        if (recorder.recordMicrophone)
            return "Microphone";
        return "No audio";
    }

    function startSelected() {
        if (!recorder.canStart)
            return;
        if (root.closePopout)
            root.closePopout();
        recorder.startRecording(recorder.selectedOutput);
    }

    Item {
        width: parent.width
        implicitHeight: Math.min(contentColumn.implicitHeight, root.maxContentHeight)
        height: implicitHeight

        DFlickable {
            anchors.fill: parent
            contentWidth: width
            contentHeight: contentColumn.implicitHeight
            clip: true

            Column {
                id: contentColumn
                width: parent.width
                spacing: Theme.spacingM

                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.errorHover
                    visible: root.recorder.status === "error" || root.recorder.lastError.length > 0
                    implicitHeight: errorColumn.implicitHeight + Theme.spacingM * 2

                    Column {
                        id: errorColumn
                        width: parent.width - Theme.spacingM * 2
                        anchors.centerIn: parent
                        spacing: Theme.spacingS

                        RowLayout {
                            width: parent.width
                            spacing: Theme.spacingS
                            DIcon { name: "warning"; size: 20; color: Theme.error }
                            StyledText {
                                Layout.fillWidth: true
                                text: "Recording error"
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.Bold
                                color: Theme.error
                            }
                        }

                        StyledText {
                            width: parent.width
                            text: root.recorder.lastError
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceText
                            wrapMode: Text.WordWrap
                        }

                        Rectangle {
                            width: 100
                            height: 30
                            radius: Theme.cornerRadius
                            color: retryMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                            StyledText { anchors.centerIn: parent; text: "Retry probe"; color: Theme.surfaceText; font.pixelSize: Theme.fontSizeSmall }
                            MouseArea {
                                id: retryMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.recorder.clearError();
                                    root.recorder.refreshCapabilities();
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.warningHover
                    visible: root.recorder.warningText.length > 0
                    implicitHeight: warningText.implicitHeight + Theme.spacingM * 2
                    StyledText {
                        id: warningText
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        text: root.recorder.warningText
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.warning
                        wrapMode: Text.WordWrap
                    }
                }

                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainerHigh
                    border.color: Theme.outline
                    border.width: 1
                    visible: root.recorder.status === "recording" || root.recorder.status === "stopping" || root.recorder.status === "preparing" || root.recorder.status === "countdown"
                    implicitHeight: activeColumn.implicitHeight + Theme.spacingM * 2

                    Column {
                        id: activeColumn
                        width: parent.width - Theme.spacingM * 2
                        anchors.centerIn: parent
                        spacing: Theme.spacingM

                        RowLayout {
                            width: parent.width
                            spacing: Theme.spacingM

                            Rectangle {
                                Layout.preferredWidth: 44
                                Layout.preferredHeight: 44
                                radius: 22
                                color: root.recorder.isRecording ? Theme.errorHover : Theme.surfaceContainerHighest
                                DIcon {
                                    anchors.centerIn: parent
                                    name: root.recorder.isRecording ? "fiber_manual_record" : (root.recorder.status === "countdown" ? "timer" : "save")
                                    size: 24
                                    color: root.recorder.isRecording ? Theme.error : Theme.primary
                                }
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 2
                                StyledText {
                                    width: parent.width
                                    text: {
                                        if (root.recorder.status === "countdown") return "Starts in " + root.recorder.countdownRemaining;
                                        if (root.recorder.status === "preparing") return "Preparing recording…";
                                        if (root.recorder.status === "stopping") return "Saving recording…";
                                        return "Recording " + root.recorder.formattedElapsed;
                                    }
                                    font.pixelSize: Theme.fontSizeMedium
                                    font.weight: Font.Bold
                                    color: root.recorder.isRecording ? Theme.error : Theme.surfaceText
                                }
                                StyledText {
                                    width: parent.width
                                    text: root.recorder.selectedOutput + " · " + root.audioLabel()
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.surfaceVariantText
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 38
                            radius: Theme.cornerRadius
                            color: activeButtonMouse.containsMouse ? Theme.error : Theme.errorHover
                            visible: root.recorder.status === "recording" || root.recorder.status === "countdown"
                            StyledText {
                                anchors.centerIn: parent
                                text: root.recorder.status === "countdown" ? "Cancel" : "Stop and Save"
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.Bold
                                color: root.recorder.status === "recording" ? Theme.errorText : Theme.error
                            }
                            MouseArea {
                                id: activeButtonMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.recorder.cancelOrStop()
                            }
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: Theme.spacingS
                    visible: !root.recorder.isBusy

                    RowLayout {
                        width: parent.width
                        StyledText {
                            Layout.fillWidth: true
                            text: "Monitor"
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.Bold
                            color: Theme.surfaceText
                        }
                        Rectangle {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 14
                            color: refreshMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
                            DIcon {
                                anchors.centerIn: parent
                                name: "refresh"
                                size: 15
                                color: Theme.surfaceText
                                RotationAnimation on rotation {
                                    running: root.recorder.status === "probing"
                                    from: 0; to: 360; duration: 900; loops: Animation.Infinite
                                }
                            }
                            MouseArea {
                                id: refreshMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.recorder.refreshCapabilities()
                            }
                        }
                    }

                    Repeater {
                        model: root.recorder.monitors
                        delegate: Rectangle {
                            width: parent.width
                            height: 62
                            radius: Theme.cornerRadius
                            color: monitorMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer
                            border.width: root.recorder.selectedOutput === modelData.name ? 2 : 1
                            border.color: root.recorder.selectedOutput === modelData.name ? Theme.primary : Theme.outline

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.spacingM
                                spacing: Theme.spacingM

                                Rectangle {
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34
                                    radius: 17
                                    color: root.recorder.selectedOutput === modelData.name ? Theme.primaryContainer : Theme.surfaceContainerHigh
                                    DIcon {
                                        anchors.centerIn: parent
                                        name: "monitor"
                                        size: 18
                                        color: root.recorder.selectedOutput === modelData.name ? Theme.primary : Theme.surfaceVariantText
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    StyledText {
                                        width: parent.width
                                        text: modelData.name
                                        font.pixelSize: Theme.fontSizeMedium
                                        font.weight: Font.Bold
                                        color: Theme.surfaceText
                                    }
                                    StyledText {
                                        width: parent.width
                                        text: modelData.width + " × " + modelData.height + " · Native"
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: Theme.surfaceVariantText
                                    }
                                }

                                DIcon {
                                    name: root.recorder.selectedOutput === modelData.name ? "radio_button_checked" : "radio_button_unchecked"
                                    size: 18
                                    color: root.recorder.selectedOutput === modelData.name ? Theme.primary : Theme.surfaceVariantText
                                }
                            }

                            MouseArea {
                                id: monitorMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.recorder.selectOutput(modelData.name)
                            }
                        }
                    }

                    StyledText {
                        width: parent.width
                        visible: root.recorder.monitors.length === 0 && root.recorder.status !== "probing"
                        text: "No monitor found"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                    }
                }

                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainerHigh
                    visible: !root.recorder.isBusy && root.recorder.backendAvailable
                    implicitHeight: summaryColumn.implicitHeight + Theme.spacingM * 2

                    Column {
                        id: summaryColumn
                        width: parent.width - Theme.spacingM * 2
                        anchors.centerIn: parent
                        spacing: Theme.spacingS

                        StyledText {
                            width: parent.width
                            text: "Recording Profile"
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.Bold
                            color: Theme.surfaceText
                        }

                        GridLayout {
                            width: parent.width
                            columns: 2
                            columnSpacing: Theme.spacingM
                            rowSpacing: Theme.spacingXS

                            StyledText { text: "Video"; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall }
                            StyledText {
                                Layout.fillWidth: true
                                text: root.recorder.maxFps + " FPS max · " + root.qualityLabel() + " · " + root.resolutionLabel()
                                color: Theme.surfaceText
                                font.pixelSize: Theme.fontSizeSmall
                                elide: Text.ElideRight
                            }
                            StyledText { text: "Audio"; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall }
                            StyledText {
                                Layout.fillWidth: true
                                text: root.audioLabel()
                                color: Theme.surfaceText
                                font.pixelSize: Theme.fontSizeSmall
                                elide: Text.ElideRight
                            }
                            StyledText { text: "Backend"; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall }
                            StyledText {
                                Layout.fillWidth: true
                                text: "GPU Screen Recorder " + root.recorder.backendVersion + " · " + root.recorder.gpuVendor
                                color: Theme.surfaceText
                                font.pixelSize: Theme.fontSizeSmall
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 44
                    radius: Theme.cornerRadius
                    visible: !root.recorder.isBusy
                    color: startMouse.containsMouse ? Theme.primaryHover : Theme.primary
                    opacity: root.recorder.canStart ? 1 : 0.45

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Theme.spacingS
                        DIcon { name: "fiber_manual_record"; size: 19; color: Theme.primaryText }
                        StyledText {
                            text: root.recorder.countdownSeconds > 0 ? "Start in " + root.recorder.countdownSeconds + " seconds" : "Start Recording"
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.Bold
                            color: Theme.primaryText
                        }
                    }

                    MouseArea {
                        id: startMouse
                        anchors.fill: parent
                        enabled: root.recorder.canStart
                        hoverEnabled: true
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.startSelected()
                    }
                }

                Item {
                    width: parent.width
                    height: 28

                    StyledText {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "VFR · MKV recommended"
                        font.pixelSize: 10
                        color: Theme.surfaceVariantText
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        radius: 14
                        color: settingsMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
                        DIcon { anchors.centerIn: parent; name: "settings"; size: 15; color: Theme.surfaceText }
                        MouseArea {
                            id: settingsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.closePopout)
                                    root.closePopout();
                                PopoutService.openSettingsWithTab("Plugins");
                            }
                        }
                    }
                }
            }
        }
    }
}
