import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import qs.DCommon.Widgets
import "./services" as Services

PluginComponent {
    id: root

    layerNamespacePlugin: "screen-recorder"

    readonly property var recorder: Services.RecorderService
    readonly property bool activeClick: recorder.isBusy

    Component.onCompleted: {
        applySettings();
        recorder.refreshCapabilities();
    }
    onPluginDataChanged: applySettings()

    function applySettings() {
        const service = Services.RecorderService;
        service.defaultMonitor = pluginData.defaultMonitor || "auto";
        service.maxFps = pluginData.maxFps !== undefined ? parseInt(pluginData.maxFps) : 60;
        if (isNaN(service.maxFps) || service.maxFps < 1)
            service.maxFps = 60;
        service.quality = pluginData.quality || "very_high";
        service.resolution = pluginData.resolution || "native";
        service.codec = pluginData.codec || "h264";
        service.container = pluginData.container || "mkv";
        service.recordCursor = pluginData.recordCursor !== false;
        service.recordSystemAudio = pluginData.recordSystemAudio !== false;
        service.systemOutput = pluginData.systemOutput || "default_output";
        service.recordMicrophone = pluginData.recordMicrophone === true;
        service.microphoneInput = pluginData.microphoneInput || "default_input";
        service.countdownSeconds = pluginData.countdownSeconds !== undefined ? parseInt(pluginData.countdownSeconds) : 3;
        if (isNaN(service.countdownSeconds) || service.countdownSeconds < 0)
            service.countdownSeconds = 3;
        service.saveDirectory = pluginData.saveDirectory || "~/Videos/ScreenRecordings";
        service.fallbackCpuEncoding = pluginData.fallbackCpuEncoding === true;
        service.notifyWhenSaved = pluginData.notifyWhenSaved !== false;

        if (!service.isBusy && service.defaultMonitor !== "auto" && service.findMonitor(service.defaultMonitor))
            service.selectedOutput = service.defaultMonitor;
    }

    pillClickAction: root.activeClick ? function() {
        Services.RecorderService.cancelOrStop();
    } : null

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            Item {
                width: Theme.iconSize - 4
                height: Theme.iconSize - 4
                anchors.verticalCenter: parent.verticalCenter

                DIcon {
                    anchors.centerIn: parent
                    name: {
                        if (root.recorder.status === "error") return "warning";
                        if (root.recorder.status === "stopping") return "save";
                        if (root.recorder.status === "countdown") return "timer";
                        if (root.recorder.status === "recording") return "stop_circle";
                        return "videocam";
                    }
                    size: Theme.iconSize - 5
                    color: root.recorder.isRecording ? Theme.error : (root.recorder.status === "error" ? Theme.warning : Theme.surfaceText)
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: -2
                    anchors.topMargin: -2
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.error
                    visible: root.recorder.isRecording

                    SequentialAnimation on opacity {
                        running: root.recorder.isRecording
                        loops: Animation.Infinite
                        NumberAnimation { from: 1; to: 0.3; duration: 650 }
                        NumberAnimation { from: 0.3; to: 1; duration: 650 }
                    }
                }
            }

            StyledText {
                visible: root.recorder.status === "countdown"
                text: root.recorder.countdownRemaining
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Bold
                color: Theme.warning
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                visible: root.recorder.status === "recording"
                text: "REC " + root.recorder.formattedElapsed
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Bold
                color: Theme.error
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                visible: root.recorder.status === "preparing"
                text: "Preparing…"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                visible: root.recorder.status === "stopping"
                text: "Saving…"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: 1

            DIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: root.recorder.isRecording ? "stop_circle" : (root.recorder.status === "error" ? "warning" : "videocam")
                size: Theme.iconSize - 5
                color: root.recorder.isRecording ? Theme.error : Theme.surfaceText
            }

            StyledText {
                visible: root.recorder.status === "recording" || root.recorder.status === "countdown"
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.recorder.status === "countdown" ? root.recorder.countdownRemaining : root.recorder.formattedElapsed
                font.pixelSize: 9
                font.weight: Font.Bold
                color: root.recorder.isRecording ? Theme.error : Theme.warning
            }
        }
    }

    popoutContent: Component {
        ScreenRecorderPopout {}
    }
    popoutWidth: 440
    popoutHeight: 620
}
