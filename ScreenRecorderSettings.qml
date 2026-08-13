import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Widgets
import "./services" as Services

PluginSettings {
    id: root
    pluginId: "screenRecorderYS"

    Component.onCompleted: Services.RecorderService.refreshCapabilities()

    StyledText {
        width: parent.width
        text: "Screen Recorder"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "GPU-accelerated Wayland recording powered by GPU Screen Recorder. Frame rate uses efficient VFR: the selected value is the maximum FPS while static scenes may store fewer frames."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    StyledText {
        width: parent.width
        text: "General"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }

    SelectionSetting {
        settingKey: "defaultMonitor"
        label: "Default Monitor"
        description: "Auto selects the first available display. You can choose another display in the recording popout before each recording."
        defaultValue: "auto"
        options: Services.RecorderService.monitorOptions
    }

    StringSetting {
        settingKey: "saveDirectory"
        label: "Save Directory"
        description: "Directory used for completed recordings. ~ and $HOME are supported."
        defaultValue: "~/Videos/ScreenRecordings"
        placeholder: "~/Videos/ScreenRecordings"
    }

    SelectionSetting {
        settingKey: "countdownSeconds"
        label: "Recording Countdown"
        description: "The popout closes before the countdown so it is not captured in the first frame."
        defaultValue: "3"
        options: [
            { label: "Off", value: "0" },
            { label: "3 seconds", value: "3" },
            { label: "5 seconds", value: "5" }
        ]
    }

    ToggleSetting {
        settingKey: "notifyWhenSaved"
        label: "Completion Notification"
        description: "Show the saved file path when recording finishes."
        defaultValue: true
    }

    StyledText {
        width: parent.width
        text: "Video"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }

    SelectionSetting {
        settingKey: "maxFps"
        label: "Maximum FPS"
        description: "VFR records up to this frame rate while avoiding duplicate frames when the screen is static."
        defaultValue: "60"
        options: ["15", "24", "30", "60", "90", "120"]
    }

    SelectionSetting {
        settingKey: "quality"
        label: "Video Quality"
        description: "Higher quality increases file size and GPU encoder load. Very High is the recommended default."
        defaultValue: "very_high"
        options: [
            { label: "Medium", value: "medium" },
            { label: "High", value: "high" },
            { label: "Very High (recommended)", value: "very_high" },
            { label: "Ultra", value: "ultra" }
        ]
    }

    SelectionSetting {
        settingKey: "resolution"
        label: "Output Resolution"
        description: "Native keeps the selected monitor's original resolution. Other choices limit and scale the output."
        defaultValue: "native"
        options: [
            { label: "Native", value: "native" },
            { label: "1080p", value: "1080p" },
            { label: "720p", value: "720p" }
        ]
    }

    SelectionSetting {
        settingKey: "codec"
        label: "Video Codec"
        description: "Available codecs are detected from the active GPU. H.264 offers the widest compatibility."
        defaultValue: "h264"
        options: Services.RecorderService.codecOptions
    }

    SelectionSetting {
        settingKey: "container"
        label: "Container"
        description: "MKV is recommended because it is more resilient to interruption. MP4 may be damaged after a forced stop."
        defaultValue: "mkv"
        options: [
            { label: "MKV (recommended)", value: "mkv" },
            { label: "MP4", value: "mp4" }
        ]
    }

    ToggleSetting {
        settingKey: "recordCursor"
        label: "Record Cursor"
        description: "Include the mouse cursor in the video."
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "fallbackCpuEncoding"
        label: "Allow CPU Encoding Fallback"
        description: "Try software H.264 if GPU encoding is unavailable. This may cause significantly higher CPU usage."
        defaultValue: false
    }

    StyledText {
        width: parent.width
        text: "Audio"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }

    ToggleSetting {
        id: systemAudioToggle
        settingKey: "recordSystemAudio"
        label: "Record System Audio"
        description: "Capture sound playing through the selected output device."
        defaultValue: true
    }

    SelectionSetting {
        visible: systemAudioToggle.value
        settingKey: "systemOutput"
        label: "System Audio Output"
        description: "Default output follows your current PipeWire/PulseAudio default device."
        defaultValue: "default_output"
        options: Services.RecorderService.systemOutputOptions
    }

    ToggleSetting {
        id: microphoneToggle
        settingKey: "recordMicrophone"
        label: "Record Microphone"
        description: "Capture your microphone together with the screen."
        defaultValue: false
    }

    SelectionSetting {
        visible: microphoneToggle.value
        settingKey: "microphoneInput"
        label: "Microphone"
        description: "Default microphone follows your current PipeWire/PulseAudio default input."
        defaultValue: "default_input"
        options: Services.RecorderService.microphoneOptions
    }

    StyledText {
        width: parent.width
        visible: systemAudioToggle.value && microphoneToggle.value
        text: "System audio and microphone will be mixed into one audio track. They cannot be adjusted separately after recording."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.warning
        wrapMode: Text.WordWrap
    }
}
