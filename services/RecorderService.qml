pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services

Singleton {
    id: root

    // Runtime state
    property string status: "idle" // idle, probing, countdown, preparing, recording, stopping, error
    property string lastError: ""
    property string warningText: ""
    property string recorderLog: ""
    property string recordingPath: ""
    property string lastSavedPath: ""
    property string selectedOutput: ""
    property int countdownRemaining: 0
    property int elapsedSeconds: 0
    property double startedAtMs: 0

    readonly property bool isRecording: status === "recording"
    readonly property bool isBusy: status === "countdown" || status === "preparing" || status === "recording" || status === "stopping"
    readonly property bool canStart: backendAvailable && monitors.length > 0 && !isBusy

    // Probed capabilities
    property bool backendAvailable: false
    property string backendVersion: ""
    property string gpuVendor: ""
    property var monitors: []
    property var codecs: []
    property var systemOutputs: []
    property var microphoneInputs: []
    property int _probePending: 0
    property string _infoSection: ""

    // Settings supplied by the widget
    property string defaultMonitor: "auto"
    property int maxFps: 60
    property string quality: "very_high"
    property string resolution: "native"
    property string codec: "h264"
    property string container: "mkv"
    property bool recordCursor: true
    property bool recordSystemAudio: true
    property string systemOutput: "default_output"
    property bool recordMicrophone: false
    property string microphoneInput: "default_input"
    property int countdownSeconds: 3
    property string saveDirectory: "~/Videos/ScreenRecordings"
    property bool fallbackCpuEncoding: false
    property bool notifyWhenSaved: true

    property bool _expectedStop: false
    property int _stopStage: 0
    property string _pendingDirectory: ""

    readonly property string formattedElapsed: {
        const minutes = Math.floor(elapsedSeconds / 60);
        const seconds = elapsedSeconds % 60;
        return String(minutes).padStart(2, "0") + ":" + String(seconds).padStart(2, "0");
    }

    readonly property var monitorOptions: {
        const result = [{ label: "Auto (focused display)", value: "auto" }];
        for (let i = 0; i < monitors.length; i++) {
            const monitor = monitors[i];
            result.push({
                label: monitor.name + " · " + monitor.width + "×" + monitor.height,
                value: monitor.name
            });
        }
        return result;
    }

    readonly property var codecOptions: {
        const labels = {
            "h264": "H.264 / AVC (recommended)",
            "hevc": "H.265 / HEVC",
            "av1": "AV1",
            "vp9": "VP9"
        };
        const result = [{ label: "Auto", value: "auto" }];
        for (let i = 0; i < codecs.length; i++) {
            const value = codecs[i];
            if (labels[value])
                result.push({ label: labels[value], value: value });
        }
        return result;
    }

    readonly property var systemOutputOptions: {
        const result = [{ label: "Default output", value: "default_output" }];
        for (let i = 0; i < systemOutputs.length; i++) {
            const device = systemOutputs[i];
            result.push({ label: device.description, value: device.name });
        }
        return result;
    }

    readonly property var microphoneOptions: {
        const result = [{ label: "Default microphone", value: "default_input" }];
        for (let i = 0; i < microphoneInputs.length; i++) {
            const device = microphoneInputs[i];
            result.push({ label: device.description, value: device.name });
        }
        return result;
    }

    Component.onCompleted: refreshCapabilities()
    Component.onDestruction: {
        if (recordProc.running)
            recordProc.signal(2);
    }

    function refreshCapabilities() {
        if (infoProc.running || monitorsProc.running || audioProc.running)
            return;
        if (!isBusy)
            status = "probing";
        lastError = "";
        _probePending = 3;
        infoProc.running = true;
        monitorsProc.running = true;
        audioProc.running = true;
    }

    function _probeFinished() {
        _probePending = Math.max(0, _probePending - 1);
        if (_probePending > 0)
            return;
        if (!backendAvailable) {
            status = "error";
            lastError = "GPU Screen Recorder is not installed or could not be started.";
        } else if (monitors.length === 0) {
            status = "error";
            lastError = "No recordable display was found.";
        } else if (!isBusy) {
            status = "idle";
        }
        if (!selectedOutput || !findMonitor(selectedOutput))
            selectedOutput = chooseDefaultOutput();
    }

    function findMonitor(name) {
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i].name === name)
                return monitors[i];
        }
        return null;
    }

    function chooseDefaultOutput() {
        if (defaultMonitor !== "auto" && findMonitor(defaultMonitor))
            return defaultMonitor;
        return monitors.length > 0 ? monitors[0].name : "";
    }

    function selectOutput(name) {
        if (findMonitor(name))
            selectedOutput = name;
    }

    function startRecording(outputName) {
        if (!canStart) {
            if (!backendAvailable)
                _fail("GPU Screen Recorder is unavailable.");
            else if (monitors.length === 0)
                _fail("No recordable display was found.");
            return;
        }

        const wanted = outputName || selectedOutput || chooseDefaultOutput();
        if (!findMonitor(wanted)) {
            _fail("The selected display is no longer available.");
            return;
        }
        selectedOutput = wanted;
        lastError = "";
        warningText = "";
        recorderLog = "";
        lastSavedPath = "";

        if (countdownSeconds > 0) {
            countdownRemaining = countdownSeconds;
            status = "countdown";
            countdownTimer.restart();
        } else {
            _prepareRecording();
        }
    }

    function cancelOrStop() {
        if (status === "countdown") {
            countdownTimer.stop();
            countdownRemaining = 0;
            status = "idle";
            return;
        }
        if (status === "preparing" && !recordProc.running) {
            status = "idle";
            return;
        }
        if (status === "recording" || recordProc.running)
            stopRecording();
    }

    function stopRecording() {
        if (!recordProc.running || status === "stopping")
            return;
        status = "stopping";
        _expectedStop = true;
        _stopStage = 1;
        recordProc.signal(2); // SIGINT: GPU Screen Recorder finalizes the file.
        stopTimer.interval = 8000;
        stopTimer.restart();
    }

    function _prepareRecording() {
        countdownTimer.stop();
        countdownRemaining = 0;
        status = "preparing";
        _pendingDirectory = expandPath(saveDirectory);
        if (!_pendingDirectory) {
            _fail("Recording directory is empty.");
            return;
        }
        mkdirProc.command = ["mkdir", "-p", _pendingDirectory];
        mkdirProc.running = true;
    }

    function _launchRecorder() {
        const monitor = findMonitor(selectedOutput);
        if (!monitor) {
            _fail("The selected display disappeared before recording started.");
            return;
        }

        const extension = container === "mp4" ? "mp4" : "mkv";
        recordingPath = _pendingDirectory + "/ScreenRecording-" + timestampForFilename() + "-" + safeName(selectedOutput) + "." + extension;

        let chosenCodec = codec;
        if (chosenCodec !== "auto" && codecs.indexOf(chosenCodec) < 0) {
            warningText = chosenCodec.toUpperCase() + " is unsupported on this GPU; using H.264.";
            chosenCodec = "h264";
        }

        const args = [
            "gpu-screen-recorder",
            "-w", selectedOutput,
            "-f", String(Math.max(1, maxFps)),
            "-fm", "vfr",
            "-q", quality,
            "-k", chosenCodec,
            "-c", extension,
            "-cursor", recordCursor ? "yes" : "no",
            "-fallback-cpu-encoding", fallbackCpuEncoding ? "yes" : "no",
            "-v", "yes"
        ];

        const resolutionValue = resolutionArgument(monitor);
        if (resolutionValue)
            args.push("-s", resolutionValue);

        const audioValue = buildAudioSource();
        if (audioValue) {
            args.push("-a", audioValue);
            args.push("-ac", extension === "mp4" ? "aac" : "opus");
            args.push("-ab", extension === "mp4" ? "192" : "160");
        }

        args.push("-o", recordingPath);
        _expectedStop = false;
        _stopStage = 0;
        recordProc.command = args;
        recordProc.running = true;
    }

    function buildAudioSource() {
        const sources = [];
        if (recordSystemAudio)
            sources.push(audioArgument(systemOutput, "default_output"));
        if (recordMicrophone)
            sources.push(audioArgument(microphoneInput, "default_input"));
        return sources.join("|");
    }

    function audioArgument(value, defaultValue) {
        if (!value || value === defaultValue)
            return defaultValue;
        if (value.indexOf("device:") === 0 || value.indexOf("app:") === 0)
            return value;
        return "device:" + value;
    }

    function resolutionArgument(monitor) {
        if (resolution === "native")
            return "";
        const portrait = monitor.height > monitor.width;
        if (resolution === "1080p")
            return portrait ? "1080x1920" : "1920x1080";
        if (resolution === "720p")
            return portrait ? "720x1280" : "1280x720";
        return "";
    }

    function expandPath(path) {
        let value = String(path || "").trim();
        const home = Quickshell.env("HOME") || "";
        if (value === "~")
            value = home;
        else if (value.indexOf("~/") === 0)
            value = home + value.substring(1);
        value = value.replace(/^\$HOME(?=\/|$)/, home);
        while (value.length > 1 && value.endsWith("/"))
            value = value.slice(0, -1);
        return value;
    }

    function safeName(value) {
        const cleaned = String(value || "output").replace(/[^A-Za-z0-9._-]+/g, "-");
        return cleaned.length > 0 ? cleaned : "output";
    }

    function timestampForFilename() {
        const date = new Date();
        function pad(value, length) { return String(value).padStart(length || 2, "0"); }
        return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
            + "_" + pad(date.getHours()) + "-" + pad(date.getMinutes()) + "-" + pad(date.getSeconds())
            + "-" + pad(date.getMilliseconds(), 3);
    }

    function _fail(message) {
        countdownTimer.stop();
        stopTimer.stop();
        lastError = String(message || "Unknown recording error");
        status = "error";
        ToastService.showError("Screen Recorder", lastError);
    }

    function clearError() {
        if (status === "error")
            status = backendAvailable && monitors.length > 0 ? "idle" : "error";
        lastError = "";
    }

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        onTriggered: {
            root.countdownRemaining -= 1;
            if (root.countdownRemaining <= 0)
                root._prepareRecording();
        }
    }

    Timer {
        id: elapsedTimer
        interval: 1000
        repeat: true
        running: root.status === "recording"
        onTriggered: root.elapsedSeconds = Math.floor((Date.now() - root.startedAtMs) / 1000)
    }

    Timer {
        id: stopTimer
        repeat: false
        onTriggered: {
            if (!recordProc.running)
                return;
            if (root._stopStage === 1) {
                root._stopStage = 2;
                recordProc.signal(15);
                interval = 2000;
                restart();
            } else {
                root._stopStage = 3;
                recordProc.signal(9);
            }
        }
    }

    Process {
        id: infoProc
        command: ["gpu-screen-recorder", "--info"]
        running: false
        onStarted: {
            root.backendAvailable = false;
            root.backendVersion = "";
            root.gpuVendor = "";
            root.codecs = [];
            root._infoSection = "";
        }
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const text = line.trim();
                if (!text)
                    return;
                if (text.indexOf("section=") === 0) {
                    root._infoSection = text.substring(8);
                    return;
                }
                const separator = text.indexOf("|");
                if (separator > 0) {
                    const key = text.substring(0, separator);
                    const value = text.substring(separator + 1);
                    if (key === "gsr_version")
                        root.backendVersion = value;
                    else if (key === "vendor")
                        root.gpuVendor = value;
                } else if (root._infoSection === "video_codecs") {
                    if (["h264", "hevc", "av1", "vp9"].indexOf(text) >= 0 && root.codecs.indexOf(text) < 0)
                        root.codecs = root.codecs.concat([text]);
                }
            }
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            root.backendAvailable = exitCode === 0;
            root._probeFinished();
        }
    }

    Process {
        id: monitorsProc
        command: ["gpu-screen-recorder", "--list-monitors"]
        running: false
        onStarted: root.monitors = []
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const text = line.trim();
                if (!text)
                    return;
                const parts = text.split("|");
                if (parts.length < 2)
                    return;
                const match = parts[1].match(/^(\d+)x(\d+)$/);
                if (!match)
                    return;
                root.monitors = root.monitors.concat([{
                    name: parts[0],
                    width: parseInt(match[1]),
                    height: parseInt(match[2])
                }]);
            }
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => root._probeFinished()
    }

    Process {
        id: audioProc
        command: ["gpu-screen-recorder", "--list-audio-devices"]
        running: false
        onStarted: {
            root.systemOutputs = [];
            root.microphoneInputs = [];
        }
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const text = line.trim();
                if (!text)
                    return;
                const separator = text.indexOf("|");
                if (separator <= 0)
                    return;
                const name = text.substring(0, separator);
                const description = text.substring(separator + 1) || name;
                if (name === "default_output" || name === "default_input")
                    return;
                const device = { name: name, description: description };
                if (name.endsWith(".monitor"))
                    root.systemOutputs = root.systemOutputs.concat([device]);
                else
                    root.microphoneInputs = root.microphoneInputs.concat([device]);
            }
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => root._probeFinished()
    }

    Process {
        id: mkdirProc
        running: false
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (root.status !== "preparing")
                return;
            if (exitCode !== 0) {
                root._fail("Could not create the recording directory: " + stderr.text.trim());
                return;
            }
            root._launchRecorder();
        }
    }

    Process {
        id: recordProc
        running: false
        onStarted: {
            root.status = "recording";
            root.startedAtMs = Date.now();
            root.elapsedSeconds = 0;
        }
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {}
        }
        stderr: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const text = line.trim();
                if (!text)
                    return;
                root.recorderLog = text;
                const lower = text.toLowerCase();
                if (lower.indexOf("error") >= 0 || lower.indexOf("failed") >= 0)
                    root.lastError = text;
            }
        }
        onExited: (exitCode, exitStatus) => {
            stopTimer.stop();
            const wasExpected = root._expectedStop;
            root._expectedStop = false;
            root._stopStage = 0;
            root.elapsedSeconds = Math.max(root.elapsedSeconds, Math.floor((Date.now() - root.startedAtMs) / 1000));

            if (exitCode === 0) {
                root.lastSavedPath = root.recordingPath;
                root.status = "idle";
                root.lastError = "";
                if (root.notifyWhenSaved)
                    ToastService.showInfo("Recording saved", root.lastSavedPath);
            } else {
                const detail = root.lastError || root.recorderLog || ("GPU Screen Recorder exited with code " + exitCode);
                root._fail((wasExpected ? "Recording could not be finalized: " : "Recording failed: ") + detail);
            }
        }
    }
}
