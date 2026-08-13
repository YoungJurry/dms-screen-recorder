# Screen Recorder YS for DankMaterialShell

A lightweight Wayland screen-recording widget for DankMaterialShell powered by [GPU Screen Recorder](https://git.dec05eba.com/gpu-screen-recorder/about/).

![Screen Recorder popout](assets/screenshot.png)

## Demo

[Watch or download the demo recording](assets/demo.mp4).

The demo was recorded with this plugin itself at 2560×1440, 60 FPS maximum, Very High quality, H.264, VFR, and mixed audio. It was remuxed to MP4 for convenient GitHub playback.

## Features

- Select one monitor from a multi-monitor setup
- Automatic native-resolution detection
- Efficient variable frame rate (VFR) recording
- Maximum FPS presets from 15 to 120
- Medium, High, Very High, and Ultra quality presets
- Native, 1080p, and 720p output
- H.264, HEVC, AV1, and VP9 when supported by the active GPU
- MKV and MP4 containers
- Optional cursor capture
- Independent system-audio and microphone toggles
- System audio and microphone mixed into one audio track when both are enabled
- Optional 3- or 5-second countdown
- DankBar recording indicator, elapsed timer, and direct stop action

## Requirements

- DankMaterialShell 1.2 or newer
- Wayland
- `gpu-screen-recorder` 5.10 or newer
- PipeWire/PulseAudio for audio recording

On Arch/CachyOS:

```bash
sudo pacman -S gpu-screen-recorder
```

## Installation

```bash
mkdir -p ~/.config/DankMaterialShell/plugins
cd ~/.config/DankMaterialShell/plugins
git clone https://github.com/smithyyang/dms-screen-recorder.git screenRecorder
dms restart
```

Then enable **Screen Recorder YS** from DMS Settings → Plugins and add it to DankBar.

## Usage

1. Enable **Screen Recorder YS** in DMS Settings → Plugins.
2. Add the widget to DankBar.
3. Click the video-camera icon.
4. Select a monitor and start recording.
5. Click the `REC` pill or the popout Stop button to finalize the file.

Recordings are saved to `~/Videos/ScreenRecordings` by default.

## Frame Rate

The FPS setting is a **maximum FPS**. VFR stores fewer frames when the screen is static, reducing file size and encoder load without changing playback speed.

## Audio

The system-audio and microphone switches are independent:

- both off: no audio
- system only: desktop/output audio
- microphone only: microphone audio
- both on: mixed into one audio track

## Notes

- MKV is recommended because it is more resilient if recording is interrupted.
- V1 records one monitor at a time.
- Strict constant-frame-rate output, region capture, pause, and replay buffer are not included in V1.

## License

MIT — see [LICENSE](LICENSE).
